package examodds.util;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;

/** 과목·권한 조회. courseCheck.jsp 와 업로드 처리(multipart 라서 getParameter 가 안 먹는다)에서 같이 쓴다. */
public final class Access {
    private Access() {}

    private static int one(Connection conn, String sql, int arg) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, arg);
            try (ResultSet rs = ps.executeQuery()) { return rs.next() ? rs.getInt(1) : 0; }
        }
    }

    public static int courseOfExam(Connection conn, int examId) throws SQLException {
        return one(conn, "SELECT course_id FROM exam WHERE exam_id=?", examId);
    }

    public static int courseOfMarket(Connection conn, int marketId) throws SQLException {
        return one(conn, "SELECT e.course_id FROM market m JOIN exam e ON e.exam_id=m.exam_id WHERE m.market_id=?", marketId);
    }

    /** 수강 중이면 보유 포인트, 아니면 -1 */
    public static long points(Connection conn, String memberId, int courseId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("SELECT points FROM enrollment WHERE member_id=? AND course_id=?")) {
            ps.setString(1, memberId);
            ps.setInt(2, courseId);
            try (ResultSet rs = ps.executeQuery()) { return rs.next() ? rs.getLong(1) : -1; }
        }
    }

    public static int toInt(String s, int dflt) {
        try { return Integer.parseInt(s.trim()); } catch (Exception e) { return dflt; }
    }
}
