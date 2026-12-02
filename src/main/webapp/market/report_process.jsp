<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8"
    errorPage="/error/error.jsp" %>
<%@ page import="java.sql.*, examodds.util.*" %>
<%@ include file="/inc/dbconn.jsp" %>
<%@ include file="/inc/loginCheck.jsp" %>
<%@ include file="/inc/courseCheck.jsp" %>
<%
  request.setCharacterEncoding("UTF-8");
  String ctx = request.getContextPath();
  int marketId = Access.toInt(request.getParameter("marketId"), 0);
  String back = ctx + "/market/view.jsp?id=" + marketId;
  if (!"POST".equals(request.getMethod())) {
    Web.go(conn, response, back);
    return;
  }
  String reason = request.getParameter("reason");
  if (!("UNJUDGEABLE".equals(reason) || "OBVIOUS".equals(reason)
      || "DUPLICATE".equals(reason) || "INAPPROPRIATE".equals(reason))) {
    Web.go(conn, response, back + "&error=bad_request");
    return;
  }
  // 자기 시장은 신고할 수 없다
  PreparedStatement pc =
      conn.prepareStatement(
          "SELECT creator_id FROM market WHERE market_id=?");
  pc.setInt(1, marketId);
  ResultSet rc = pc.executeQuery();
  boolean own = rc.next() && loginId.equals(rc.getString(1));
  rc.close();
  pc.close();
  if (own) {
    Web.go(conn, response, back + "&error=bad_request");
    return;
  }
  try {
    PreparedStatement ins =
        conn.prepareStatement(
            "INSERT INTO report(market_id, member_id, reason) VALUES(?,?,?)");
    ins.setInt(1, marketId);
    ins.setString(2, loginId);
    ins.setString(3, reason);
    ins.executeUpdate();
    ins.close();
  } catch (SQLIntegrityConstraintViolationException dup) {
    Web.go(conn, response, back + "&error=already_reported");
    return;
  }
  // 신고 3건이면 HIDDEN (진행 중인 시장만).
  // MySQL 은 SET 을 왼쪽부터 평가해 이미 증가한 report_count 를 읽으므로, status 를 먼저 대입한다.
  PreparedStatement up =
      conn.prepareStatement(
          "UPDATE market SET status = IF(report_count + 1 >= 3 AND status = "
              + "'OPEN', 'HIDDEN', status), report_count = report_count + 1 "
              + "WHERE market_id = ?");
  up.setInt(1, marketId);
  up.executeUpdate();
  up.close();
  Web.go(conn, response, back + "&msg=reported");
%>
