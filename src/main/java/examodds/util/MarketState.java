package examodds.util;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;

/**
 * 상태 갱신과 포인트 이동. 스케줄러 없이 페이지를 열 때 refresh() 가 시각을 확인해 전환한다.
 * 포인트가 오가는 buy / settle / voidMarket 은 트랜잭션 하나로 묶는다.
 */
public final class MarketState {
    public static final int PROPOSER_REWARD = 10;
    public static final int DISPUTE_LIMIT = 3;

    private MarketState() {}

    // ---------- 상태 갱신 ----------

    /** 시장 하나 */
    public static void refresh(Connection conn, int marketId) throws SQLException {
        refreshWhere(conn, "m.market_id = ?", marketId);
    }

    /** 시험 하나의 모든 시장 (목록 화면) */
    public static void refreshExam(Connection conn, int examId) throws SQLException {
        refreshWhere(conn, "m.exam_id = ?", examId);
    }

    /** 과목 하나의 모든 시장 (과목 홈, 마이페이지) */
    public static void refreshCourse(Connection conn, int courseId) throws SQLException {
        refreshWhere(conn, "m.exam_id IN (SELECT exam_id FROM exam WHERE course_id = ?)", courseId);
    }

    private static void refreshWhere(Connection conn, String cond, int arg) throws SQLException {
        // OPEN -> CLOSED
        try (PreparedStatement ps = conn.prepareStatement(
                "UPDATE market m SET m.status='CLOSED' WHERE m.status='OPEN' AND m.close_at <= NOW() AND " + cond)) {
            ps.setInt(1, arg);
            ps.executeUpdate();
        }
        // PROPOSED -> DISPUTED (이의 3건 이상: 이의는 줄지 않으므로 마감을 기다리지 않는다)
        //          -> SETTLED  (마감이 지났고 이의 3건 미만)
        List<int[]> due = new ArrayList<>();   // {marketId, optionId, disputeCount, deadlinePassed}
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT m.market_id, r.option_id, (SELECT COUNT(*) FROM dispute d WHERE d.resolution_id = r.resolution_id) dc, " +
                "(r.deadline <= NOW()) past " +
                "FROM market m JOIN resolution r ON r.market_id = m.market_id AND r.status = 'PENDING' " +
                "WHERE m.status='PROPOSED' AND " + cond)) {
            ps.setInt(1, arg);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) due.add(new int[]{rs.getInt(1), rs.getInt(2), rs.getInt(3), rs.getInt(4)});
            }
        }
        for (int[] d : due) {
            if (d[2] >= DISPUTE_LIMIT) {
                markDisputed(conn, d[0]);
            } else if (d[3] == 1) {
                settle(conn, d[0], d[1]);
            }
        }
    }

    /** 이의가 한도에 닿았을 때 (dispute_process 에서도 호출) */
    public static void markDisputed(Connection conn, int marketId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement(
                "UPDATE market SET status='DISPUTED' WHERE market_id=? AND status='PROPOSED'")) {
            ps.setInt(1, marketId);
            ps.executeUpdate();
        }
    }

    // ---------- 예측 참여 ----------

    /** 선택지를 shares주 산다. 차감한 포인트를 돌려준다. 실패하면 TradeException(code). */
    public static long buy(Connection conn, String memberId, int marketId, int optionId, int shares, String memo)
            throws SQLException {
        if (shares < 1 || shares > 50) throw new TradeException("bad_shares");
        boolean prevAuto = conn.getAutoCommit();
        conn.setAutoCommit(false);
        try {
            // 1) 시장 잠금 + 상태·마감 확인, 과목 id 얻기
            int courseId;
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT m.status, (m.close_at <= NOW()) AS past, e.course_id FROM market m " +
                    "JOIN exam e ON e.exam_id = m.exam_id WHERE m.market_id = ? FOR UPDATE")) {
                ps.setInt(1, marketId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) throw new TradeException("no_market");
                    if (!"OPEN".equals(rs.getString(1)) || rs.getInt(2) == 1) throw new TradeException("closed");
                    courseId = rs.getInt(3);
                }
            }
            // 2) 선택지 q 읽기 (sort_no 순)
            List<Integer> ids = new ArrayList<>();
            List<Integer> qs = new ArrayList<>();
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT option_id, q FROM market_option WHERE market_id = ? ORDER BY sort_no FOR UPDATE")) {
                ps.setInt(1, marketId);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) { ids.add(rs.getInt(1)); qs.add(rs.getInt(2)); }
                }
            }
            int k = ids.indexOf(optionId);
            if (k < 0) throw new TradeException("bad_option");
            int[] q = new int[qs.size()];
            for (int i = 0; i < q.length; i++) q[i] = qs.get(i);
            // 3) 지갑 잠금
            long points;
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT points FROM enrollment WHERE member_id = ? AND course_id = ? FOR UPDATE")) {
                ps.setString(1, memberId);
                ps.setInt(2, courseId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) throw new TradeException("not_enrolled");
                    points = rs.getLong(1);
                }
            }
            long cost = Lmsr.costToBuy(q, k, shares);
            if (cost > points) throw new TradeException("no_points");
            // 4) 포인트 차감, q 증가
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE enrollment SET points = points - ? WHERE member_id = ? AND course_id = ?")) {
                ps.setLong(1, cost); ps.setString(2, memberId); ps.setInt(3, courseId);
                ps.executeUpdate();
            }
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE market_option SET q = q + ? WHERE option_id = ?")) {
                ps.setInt(1, shares); ps.setInt(2, optionId);
                ps.executeUpdate();
            }
            // 5) 기록
            int[] after = q.clone();
            after[k] += shares;
            double probAfter = Lmsr.prices(after)[k];
            try (PreparedStatement ps = conn.prepareStatement(
                    "INSERT INTO trade(market_id, option_id, member_id, shares, cost, prob_after, memo) VALUES(?,?,?,?,?,?,?)")) {
                ps.setInt(1, marketId); ps.setInt(2, optionId); ps.setString(3, memberId);
                ps.setInt(4, shares); ps.setLong(5, cost); ps.setDouble(6, probAfter);
                String m = memo == null ? "" : memo.trim();
                if (m.isEmpty()) ps.setNull(7, java.sql.Types.VARCHAR); else ps.setString(7, m);
                ps.executeUpdate();
            }
            conn.commit();
            return cost;
        } catch (SQLException | RuntimeException e) {
            conn.rollback();
            throw e;
        } finally {
            conn.setAutoCommit(prevAuto);
        }
    }

    // ---------- 정산 ----------

    /**
     * 정답 선택지로 정산한다. 정답 1주당 100P. 제안이 그대로 확정되면 제안자에게 10P.
     * 이미 정산됐거나 상태가 맞지 않으면 아무것도 하지 않고 false.
     */
    public static boolean settle(Connection conn, int marketId, int winOptionId) throws SQLException {
        boolean prevAuto = conn.getAutoCommit();
        conn.setAutoCommit(false);
        try {
            int courseId;
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT e.course_id FROM market m JOIN exam e ON e.exam_id = m.exam_id " +
                    "JOIN market_option o ON o.market_id = m.market_id AND o.option_id = ? WHERE m.market_id = ?")) {
                ps.setInt(1, winOptionId); ps.setInt(2, marketId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) { conn.rollback(); return false; }
                    courseId = rs.getInt(1);
                }
            }
            // 1) 중복 정산 방지: 상태 전환이 한 번만 성공한다
            int n;
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE market SET status='SETTLED', result_option_id=? " +
                    "WHERE market_id=? AND status IN ('PROPOSED','DISPUTED')")) {
                ps.setInt(1, winOptionId); ps.setInt(2, marketId);
                n = ps.executeUpdate();
            }
            if (n != 1) { conn.rollback(); return false; }
            // 2) 정산금 지급
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE enrollment en JOIN (" +
                    "  SELECT member_id, SUM(shares) s FROM trade WHERE option_id = ? GROUP BY member_id) w " +
                    "ON en.member_id = w.member_id SET en.points = en.points + w.s * " + Lmsr.UNIT + " " +
                    "WHERE en.course_id = ? AND w.s > 0")) {
                ps.setInt(1, winOptionId); ps.setInt(2, courseId);
                ps.executeUpdate();
            }
            // 3) 제안 처리: 같은 결과면 ACCEPTED + 제안자 보상, 아니면 REJECTED
            String proposer = null;
            int proposedOption = 0;
            int resId = 0;
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT resolution_id, proposer_id, option_id FROM resolution " +
                    "WHERE market_id=? AND status='PENDING' FOR UPDATE")) {
                ps.setInt(1, marketId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) { resId = rs.getInt(1); proposer = rs.getString(2); proposedOption = rs.getInt(3); }
                }
            }
            if (resId != 0) {
                boolean accepted = proposedOption == winOptionId;
                try (PreparedStatement ps = conn.prepareStatement("UPDATE resolution SET status=? WHERE resolution_id=?")) {
                    ps.setString(1, accepted ? "ACCEPTED" : "REJECTED"); ps.setInt(2, resId);
                    ps.executeUpdate();
                }
                if (accepted) {
                    try (PreparedStatement ps = conn.prepareStatement(
                            "UPDATE enrollment SET points = points + ? WHERE member_id=? AND course_id=?")) {
                        ps.setInt(1, PROPOSER_REWARD); ps.setString(2, proposer); ps.setInt(3, courseId);
                        ps.executeUpdate();
                    }
                }
            }
            conn.commit();
            return true;
        } catch (SQLException | RuntimeException e) {
            conn.rollback();
            throw e;
        } finally {
            conn.setAutoCommit(prevAuto);
        }
    }

    /** 무효 처리: 참여자 각자가 쓴 포인트를 그대로 돌려준다. */
    public static boolean voidMarket(Connection conn, int marketId) throws SQLException {
        boolean prevAuto = conn.getAutoCommit();
        conn.setAutoCommit(false);
        try {
            int courseId;
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT e.course_id FROM market m JOIN exam e ON e.exam_id = m.exam_id WHERE m.market_id = ?")) {
                ps.setInt(1, marketId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) { conn.rollback(); return false; }
                    courseId = rs.getInt(1);
                }
            }
            int n;
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE market SET status='VOID', result_option_id=NULL WHERE market_id=? " +
                    "AND status IN ('OPEN','CLOSED','PROPOSED','DISPUTED','HIDDEN')")) {
                ps.setInt(1, marketId);
                n = ps.executeUpdate();
            }
            if (n != 1) { conn.rollback(); return false; }
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE enrollment en JOIN (" +
                    "  SELECT member_id, SUM(cost) c FROM trade WHERE market_id = ? GROUP BY member_id) w " +
                    "ON en.member_id = w.member_id SET en.points = en.points + w.c WHERE en.course_id = ?")) {
                ps.setInt(1, marketId); ps.setInt(2, courseId);
                ps.executeUpdate();
            }
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE resolution SET status='REJECTED' WHERE market_id=? AND status='PENDING'")) {
                ps.setInt(1, marketId);
                ps.executeUpdate();
            }
            conn.commit();
            return true;
        } catch (SQLException | RuntimeException e) {
            conn.rollback();
            throw e;
        } finally {
            conn.setAutoCommit(prevAuto);
        }
    }
}
