package examodds.util;

import examodds.dto.Option;
import java.sql.*;
import java.util.*;

/** 시장 목록·확률표용 행 조회. 선택지별 확률은 Lmsr 로 계산한다. */
public final class Board {
  private Board() {}

  public static class Row {
    public int id, examId, participants;
    public String question, type, status, creatorId, creatorName, examTitle;
    public Timestamp closeAt, createdAt;
    public List<Option> options = new ArrayList<>();
    public double[] prob;
    public String lastMemo, lastMemoBy;
    public boolean memoLocked; // 이 시험에 참여하지 않아 메모를 볼 수 없음

    /** 선두 선택지 번호 */
    public int lead() {
      int k = 0;
      for (int i = 1; i < prob.length; i++) if (prob[i] > prob[k]) k = i;
      return k;
    }

    /** 확신도: 예/아니오는 |p-0.5|, 그 밖에는 선두 확률. 클수록 반이 확신하는 항목. */
    public double conviction() {
      if ("YESNO".equals(type)) return Math.abs(prob[0] - 0.5);
      return prob[lead()];
    }

    /** 확률표의 '예측' 열이 보여줄 선택지: 예/아니오형은 "예", 나머지는 선두 */
    public int shown() {
      return "YESNO".equals(type) ? 0 : lead();
    }
  }

  /**
   * @param where "m.exam_id = ? AND m.status <> 'HIDDEN'" 처럼 market m, exam e, member cm 을 쓰는 조건
   * @param args where 의 ? 값 (Integer 또는 String)
   * @param viewer 메모 열람권 판단용 회원 id (참여한 시험의 메모만 보인다)
   */
  public static List<Row> load(Connection conn, String where, List<Object> args, String viewer)
      throws SQLException {
    List<Row> rows = new ArrayList<>();
    Map<Integer, Row> byId = new HashMap<>();
    String sql =
        "SELECT m.market_id, m.exam_id, e.title, m.question, m.type, m.status, m.creator_id,       "
            + " cm.name, m.close_at, m.created_at,  (SELECT COUNT(DISTINCT t.member_id) FROM trade"
            + " t WHERE t.market_id = m.market_id) AS participants,  (SELECT t.memo FROM trade t"
            + " WHERE t.market_id = m.market_id AND t.memo IS NOT NULL   ORDER BY t.trade_id DESC"
            + " LIMIT 1) AS last_memo,  (SELECT tm.name FROM trade t JOIN member tm ON tm.id ="
            + " t.member_id   WHERE t.market_id = m.market_id AND t.memo IS NOT NULL   ORDER BY"
            + " t.trade_id DESC LIMIT 1) AS last_by,  EXISTS(SELECT 1 FROM trade t2 JOIN market m2"
            + " ON m2.market_id = t2.market_id         WHERE m2.exam_id = m.exam_id AND"
            + " t2.member_id = ?) AS joined FROM market m JOIN exam e ON e.exam_id = m.exam_id JOIN"
            + " member cm ON cm.id = m.creator_id WHERE "
            + where;
    try (PreparedStatement ps = conn.prepareStatement(sql)) {
      ps.setString(1, viewer);
      int i = 2;
      for (Object a : args) {
        if (a instanceof Integer) ps.setInt(i++, (Integer) a);
        else ps.setString(i++, String.valueOf(a));
      }
      try (ResultSet rs = ps.executeQuery()) {
        while (rs.next()) {
          Row r = new Row();
          r.id = rs.getInt(1);
          r.examId = rs.getInt(2);
          r.examTitle = rs.getString(3);
          r.question = rs.getString(4);
          r.type = rs.getString(5);
          r.status = rs.getString(6);
          r.creatorId = rs.getString(7);
          r.creatorName = rs.getString(8);
          r.closeAt = rs.getTimestamp(9);
          r.createdAt = rs.getTimestamp(10);
          r.participants = rs.getInt(11);
          boolean joined = rs.getInt(14) == 1;
          r.memoLocked = !joined;
          if (joined) {
            r.lastMemo = rs.getString(12);
            r.lastMemoBy = rs.getString(13);
          }
          rows.add(r);
          byId.put(r.id, r);
        }
      }
    }
    if (rows.isEmpty()) return rows;
    StringBuilder in = new StringBuilder();
    for (Row r : rows) in.append(in.length() == 0 ? "" : ",").append(r.id);
    try (PreparedStatement ps =
            conn.prepareStatement(
                "SELECT option_id, market_id, label, q, sort_no FROM market_option "
                    + "WHERE market_id IN ("
                    + in
                    + ") ORDER BY market_id, sort_no");
        ResultSet rs = ps.executeQuery()) {
      while (rs.next()) {
        Option o = new Option();
        o.setId(rs.getInt(1));
        o.setMarketId(rs.getInt(2));
        o.setLabel(rs.getString(3));
        o.setQ(rs.getInt(4));
        o.setSortNo(rs.getInt(5));
        byId.get(o.getMarketId()).options.add(o);
      }
    }
    for (Row r : rows) {
      int[] q = new int[r.options.size()];
      for (int i = 0; i < q.length; i++) q[i] = r.options.get(i).getQ();
      r.prob = Lmsr.prices(q);
    }
    return rows;
  }
}
