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
  reason = reason == null ? "" : reason.trim();
  if (!Validator.disputeReason(reason)) {
    Web.go(conn, response, back + "&error=valid.dispute");
    return;
  }
  MarketState.refresh(conn, marketId);
  // 조건: 상태 PROPOSED, 마감 전, 제안자가 아님 (수강생 확인은 courseCheck 가 했다)
  PreparedStatement ps =
      conn.prepareStatement(
          "SELECT r.resolution_id, r.proposer_id, (r.deadline > NOW()) FROM "
              + "resolution r JOIN market m ON m.market_id=r.market_id "
              + "WHERE r.market_id=? AND r.status='PENDING' AND "
              + "m.status='PROPOSED'");
  ps.setInt(1, marketId);
  ResultSet rs = ps.executeQuery();
  if (!rs.next() || rs.getInt(3) != 1) {
    rs.close();
    ps.close();
    Web.go(conn, response, back + "&error=dispute_closed");
    return;
  }
  int resId = rs.getInt(1);
  String proposer = rs.getString(2);
  rs.close();
  ps.close();
  if (proposer.equals(loginId)) {
    Web.go(conn, response, back + "&error=own_proposal");
    return;
  }
  try {
    PreparedStatement ins =
        conn.prepareStatement(
            "INSERT INTO dispute(resolution_id, member_id, reason) "
                + "VALUES(?,?,?)");
    ins.setInt(1, resId);
    ins.setString(2, loginId);
    ins.setString(3, reason);
    ins.executeUpdate();
    ins.close();
  } catch (SQLIntegrityConstraintViolationException dup) {
    // PK(resolution_id, member_id): 1인 1회
    Web.go(conn, response, back + "&error=already_disputed");
    return;
  }
  // 이의는 줄지 않으므로 3건이 되면 바로 관리자 검토로 넘어간다
  MarketState.refresh(conn, marketId);
  Web.go(conn, response, back + "&msg=disputed");
%>
