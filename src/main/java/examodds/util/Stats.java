package examodds.util;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.*;

/**
 * 적중률, 배지, 총자산. 설계서 2.4절, 7.11절.
 * 별도 테이블 없이 화면을 그릴 때 market 과 trade 에서 계산한다.
 */
public final class Stats {
    public static final String SHARP = "SHARP";             // 출제각 감별사
    public static final String ORACLE = "ORACLE";           // 예언자
    public static final String CONTRARIAN = "CONTRARIAN";   // 역발상
    public static final String PIONEER = "PIONEER";         // 개척자

    private Stats() {}

    /** 한 과목의 회원별 계산 결과 */
    public static class Result {
        /** memberId -> {정산된 시장 중 참여한 수, 적중 수} */
        public final Map<String, int[]> hits = new HashMap<>();
        /** memberId -> 시험 제목 -> {참여, 적중} (배지 툴팁용, 시험 일정 순) */
        public final Map<String, Map<String, int[]>> examHits = new HashMap<>();
        /** memberId -> 배지 키 */
        public final Map<String, Set<String>> badges = new HashMap<>();
        /** memberId -> 시험 제목 -> 정산 손익 */
        public final Map<String, Map<String, Long>> pnl = new HashMap<>();

        public int[] hit(String memberId) {
            int[] h = hits.get(memberId);
            return h == null ? new int[]{0, 0} : h;
        }

        public int rate(String memberId) {
            int[] h = hit(memberId);
            return h[0] == 0 ? 0 : (int) Math.round(h[1] * 100.0 / h[0]);
        }

        public Set<String> badgesOf(String memberId) {
            Set<String> s = badges.get(memberId);
            return s == null ? Collections.<String>emptySet() : s;
        }
    }

    private static class Mk {
        int id, examId; String creator, status; int result;
        List<Integer> optionIds = new ArrayList<>();
    }

    private static class Tr {
        int market, option, shares; long cost; String member;
    }

    public static Result compute(Connection conn, int courseId) throws SQLException {
        Result res = new Result();

        Map<Integer, String> examTitle = new LinkedHashMap<>();
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT exam_id, title FROM exam WHERE course_id=? ORDER BY exam_at")) {
            ps.setInt(1, courseId);
            try (ResultSet rs = ps.executeQuery()) { while (rs.next()) examTitle.put(rs.getInt(1), rs.getString(2)); }
        }
        if (examTitle.isEmpty()) return res;

        Map<Integer, Mk> markets = new LinkedHashMap<>();
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT m.market_id, m.exam_id, m.creator_id, m.status, IFNULL(m.result_option_id,0) " +
                "FROM market m JOIN exam e ON e.exam_id = m.exam_id WHERE e.course_id=? ORDER BY m.market_id")) {
            ps.setInt(1, courseId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Mk m = new Mk();
                    m.id = rs.getInt(1); m.examId = rs.getInt(2); m.creator = rs.getString(3);
                    m.status = rs.getString(4); m.result = rs.getInt(5);
                    markets.put(m.id, m);
                }
            }
        }
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT o.market_id, o.option_id FROM market_option o JOIN market m ON m.market_id=o.market_id " +
                "JOIN exam e ON e.exam_id=m.exam_id WHERE e.course_id=? ORDER BY o.market_id, o.sort_no")) {
            ps.setInt(1, courseId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) markets.get(rs.getInt(1)).optionIds.add(rs.getInt(2));
            }
        }
        List<Tr> trades = new ArrayList<>();
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT t.market_id, t.option_id, t.member_id, t.shares, t.cost FROM trade t " +
                "JOIN market m ON m.market_id=t.market_id JOIN exam e ON e.exam_id=m.exam_id " +
                "WHERE e.course_id=? ORDER BY t.trade_id")) {
            ps.setInt(1, courseId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Tr t = new Tr();
                    t.market = rs.getInt(1); t.option = rs.getInt(2); t.member = rs.getString(3);
                    t.shares = rs.getInt(4); t.cost = rs.getLong(5);
                    trades.add(t);
                }
            }
        }

        // 시장별: 회원 -> 선택지 -> 보유 수량 / 사용 포인트, 시점별 가격(역발상)
        Map<Integer, Map<String, Map<Integer, Integer>>> held = new HashMap<>();
        Map<Integer, Map<String, Long>> spent = new HashMap<>();
        Map<Integer, int[]> q = new HashMap<>();
        Map<Integer, Set<String>> contrarians = new HashMap<>();   // 시장 -> 30% 이하에서 정답을 산 회원
        for (Tr t : trades) {
            Mk m = markets.get(t.market);
            held.computeIfAbsent(t.market, k -> new HashMap<>())
                .computeIfAbsent(t.member, k -> new HashMap<>()).merge(t.option, t.shares, Integer::sum);
            spent.computeIfAbsent(t.market, k -> new HashMap<>()).merge(t.member, t.cost, Long::sum);
            int[] cur = q.computeIfAbsent(t.market, k -> new int[m.optionIds.size()]);
            int idx = m.optionIds.indexOf(t.option);
            if (idx < 0) continue;
            if (t.shares > 0 && "SETTLED".equals(m.status) && t.option == m.result && Lmsr.prices(cur)[idx] <= 0.30) {
                contrarians.computeIfAbsent(t.market, k -> new HashSet<>()).add(t.member);
            }
            cur[idx] += t.shares;
        }

        Map<Integer, Map<String, Long>> examPnl = new HashMap<>();   // 시험 -> 회원 -> 손익
        Map<Integer, Boolean> examDone = new HashMap<>();
        Map<Integer, Boolean> examHasSettled = new HashMap<>();
        for (Mk m : markets.values()) {
            boolean fin = "SETTLED".equals(m.status) || "VOID".equals(m.status);
            examDone.merge(m.examId, fin, (a, b) -> a && b);
            if ("SETTLED".equals(m.status)) examHasSettled.put(m.examId, true);
        }

        for (Mk m : markets.values()) {
            if (!"SETTLED".equals(m.status)) continue;
            Map<String, Map<Integer, Integer>> byMember = held.getOrDefault(m.id, Collections.emptyMap());
            for (Map.Entry<String, Map<Integer, Integer>> e : byMember.entrySet()) {
                String who = e.getKey();
                // 적중: 가장 많이 보유한 선택지(동률이면 sort_no 앞쪽)가 정답
                int best = -1, bestQty = 0;
                for (int oid : m.optionIds) {
                    int qty = e.getValue().getOrDefault(oid, 0);
                    if (qty > bestQty) { bestQty = qty; best = oid; }
                }
                if (best < 0) continue;
                int[] h = res.hits.computeIfAbsent(who, k -> new int[2]);
                h[0]++;
                int[] eh = res.examHits.computeIfAbsent(who, k -> new LinkedHashMap<>())
                    .computeIfAbsent(examTitle.get(m.examId), k -> new int[2]);
                eh[0]++;
                if (best == m.result) { h[1]++; eh[1]++; }
                long payout = (long) e.getValue().getOrDefault(m.result, 0) * Lmsr.UNIT;
                long net = payout - spent.getOrDefault(m.id, Collections.emptyMap()).getOrDefault(who, 0L);
                examPnl.computeIfAbsent(m.examId, k -> new HashMap<>()).merge(who, net, Long::sum);
                res.pnl.computeIfAbsent(who, k -> new LinkedHashMap<>()).merge(examTitle.get(m.examId), net, Long::sum);
            }
            // 역발상
            for (String who : contrarians.getOrDefault(m.id, Collections.emptySet())) add(res, who, CONTRARIAN);
            // 개척자: 개설한 시장에 5명 이상 참여하고 정상 정산됨
            if (byMember.size() >= 5) add(res, m.creator, PIONEER);
        }
        // 감별사: 정산된 시장 5개 이상 참여, 적중률 70% 이상
        for (Map.Entry<String, int[]> e : res.hits.entrySet()) {
            int[] h = e.getValue();
            if (h[0] >= 5 && h[1] * 10 >= h[0] * 7) add(res, e.getKey(), SHARP);
        }
        // 예언자: 모든 시장이 끝난 시험에서 정산 손익 1위 (동률 포함, 이익이 있어야 함)
        for (Map.Entry<Integer, Map<String, Long>> e : examPnl.entrySet()) {
            if (!Boolean.TRUE.equals(examDone.get(e.getKey())) || !Boolean.TRUE.equals(examHasSettled.get(e.getKey()))) continue;
            long top = Long.MIN_VALUE;
            for (long v : e.getValue().values()) top = Math.max(top, v);
            if (top <= 0) continue;
            for (Map.Entry<String, Long> p : e.getValue().entrySet()) if (p.getValue() == top) add(res, p.getKey(), ORACLE);
        }
        return res;
    }

    private static void add(Result r, String member, String badge) {
        r.badges.computeIfAbsent(member, k -> new LinkedHashSet<>()).add(badge);
    }

    /** 진행 중인 포지션의 현재 가치 (Σ 보유 수량 × 현재 확률 × 100). 회원별. */
    public static Map<String, Long> positionValues(Connection conn, int courseId) throws SQLException {
        Map<Integer, List<int[]>> opts = new HashMap<>();   // 시장 -> [{optionId, q}...] sort_no 순
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT o.market_id, o.option_id, o.q FROM market_option o JOIN market m ON m.market_id=o.market_id " +
                "JOIN exam e ON e.exam_id=m.exam_id WHERE e.course_id=? AND m.status NOT IN ('SETTLED','VOID') " +
                "ORDER BY o.market_id, o.sort_no")) {
            ps.setInt(1, courseId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) opts.computeIfAbsent(rs.getInt(1), k -> new ArrayList<>())
                    .add(new int[]{rs.getInt(2), rs.getInt(3)});
            }
        }
        Map<Integer, double[]> prices = new HashMap<>();
        Map<Integer, List<Integer>> optIds = new HashMap<>();
        for (Map.Entry<Integer, List<int[]>> e : opts.entrySet()) {
            int[] q = new int[e.getValue().size()];
            List<Integer> ids = new ArrayList<>();
            for (int i = 0; i < q.length; i++) { ids.add(e.getValue().get(i)[0]); q[i] = e.getValue().get(i)[1]; }
            prices.put(e.getKey(), Lmsr.prices(q));
            optIds.put(e.getKey(), ids);
        }
        Map<String, Double> sum = new HashMap<>();
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT t.market_id, t.member_id, t.option_id, SUM(t.shares) FROM trade t " +
                "JOIN market m ON m.market_id=t.market_id JOIN exam e ON e.exam_id=m.exam_id " +
                "WHERE e.course_id=? AND m.status NOT IN ('SETTLED','VOID') GROUP BY t.market_id, t.member_id, t.option_id")) {
            ps.setInt(1, courseId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    List<Integer> ids = optIds.get(rs.getInt(1));
                    if (ids == null) continue;
                    int k = ids.indexOf(rs.getInt(3));
                    if (k < 0) continue;
                    sum.merge(rs.getString(2), rs.getInt(4) * prices.get(rs.getInt(1))[k] * Lmsr.UNIT, Double::sum);
                }
            }
        }
        Map<String, Long> out = new HashMap<>();
        for (Map.Entry<String, Double> e : sum.entrySet()) out.put(e.getKey(), Math.round(e.getValue()));
        return out;
    }

    public static class Standing {
        public String id, name;
        public long points, assets;
        public int rank;
    }

    /** 랭킹: 총자산(보유 포인트 + 진행 중 포지션의 현재 가치) 내림차순, 동률이면 포인트 순 */
    public static List<Standing> standings(Connection conn, int courseId) throws SQLException {
        Map<String, Long> pv = positionValues(conn, courseId);
        List<Standing> list = new ArrayList<>();
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT m.id, m.name, en.points FROM enrollment en "
                        + "JOIN member m ON m.id = en.member_id WHERE en.course_id = ?")) {
            ps.setInt(1, courseId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Standing s = new Standing();
                    s.id = rs.getString(1); s.name = rs.getString(2); s.points = rs.getLong(3);
                    s.assets = s.points + pv.getOrDefault(s.id, 0L);
                    list.add(s);
                }
            }
        }
        list.sort((a, b) -> a.assets != b.assets ? Long.compare(b.assets, a.assets) : Long.compare(b.points, a.points));
        for (int i = 0; i < list.size(); i++) list.get(i).rank = i + 1;
        return list;
    }
}
