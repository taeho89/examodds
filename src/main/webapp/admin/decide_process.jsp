<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8"
    errorPage="/error/error.jsp" %>
<%@ page import="java.sql.*, examodds.util.*" %>
<%@ include file="/inc/dbconn.jsp" %>
<%@ include file="/inc/loginCheck.jsp" %>
<%@ include file="/inc/adminCheck.jsp" %>
<%
  request.setCharacterEncoding("UTF-8");
  String ctx = request.getContextPath();
  String back = ctx + "/admin/manage.jsp";
  if (!"POST".equals(request.getMethod())) {
    Web.go(conn, response, back);
    return;
  }
  int marketId = Access.toInt(request.getParameter("marketId"), 0);
  String action = request.getParameter("action");
  // 관리자가 결정하면 정산(settle) 또는 무효(voidMarket) 를 트랜잭션으로 처리한다
  boolean done = false;
  if ("settle".equals(action)) {
    int optionId = Access.toInt(request.getParameter("optionId"), 0);
    done = MarketState.settle(conn, marketId, optionId);
  } else if ("void".equals(action)) {
    done = MarketState.voidMarket(conn, marketId);
  } else if ("restore".equals(action)) {
    // HIDDEN 복구: OPEN 으로, 신고 수 0 (신고 기록도 지워 다시 신고할 수 있게)
    conn.setAutoCommit(false);
    try {
      PreparedStatement up =
          conn.prepareStatement(
              "UPDATE market SET status='OPEN', report_count=0 WHERE "
                  + "market_id=? AND status='HIDDEN'");
      up.setInt(1, marketId);
      int n = up.executeUpdate();
      up.close();
      if (n == 1) {
        PreparedStatement del =
            conn.prepareStatement(
                "DELETE FROM report WHERE market_id=?");
        del.setInt(1, marketId);
        del.executeUpdate();
        del.close();
      }
      conn.commit();
      done = n == 1;
    } catch (SQLException ex) {
      conn.rollback();
      throw ex;
    }
  }
  Web.go(conn, response,
      back + (done ? "?msg=decided" : "?error=already_decided"));
%>
