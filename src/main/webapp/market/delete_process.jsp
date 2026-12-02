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
  // 개설자 본인이고, 참여(거래)가 0건일 때만 삭제할 수 있다
  PreparedStatement ps =
      conn.prepareStatement(
          "SELECT creator_id, exam_id, status FROM market WHERE market_id=?");
  ps.setInt(1, marketId);
  ResultSet rs = ps.executeQuery();
  if (!rs.next() || !loginId.equals(rs.getString(1))) {
    rs.close();
    ps.close();
    Web.go(conn, response, back + "&error=forbidden");
    return;
  }
  int examId = rs.getInt(2);
  rs.close();
  ps.close();
  PreparedStatement pc =
      conn.prepareStatement(
          "SELECT COUNT(*) FROM trade WHERE market_id=?");
  pc.setInt(1, marketId);
  ResultSet rc = pc.executeQuery();
  rc.next();
  int trades = rc.getInt(1);
  rc.close();
  pc.close();
  if (trades > 0) {
    Web.go(conn, response, back + "&error=has_trades");
    return;
  }
  PreparedStatement del =
      conn.prepareStatement(
          "DELETE FROM market WHERE market_id=? AND creator_id=?");
  del.setInt(1, marketId);
  del.setString(2, loginId);
  del.executeUpdate();
  del.close();
  Web.go(conn, response,
      ctx + "/market/list.jsp?examId=" + examId + "&msg=deleted");
%>
