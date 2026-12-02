<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8"
    errorPage="/error/error.jsp" %>
<%@ page import="java.sql.*, examodds.util.*" %>
<%@ include file="/inc/dbconn.jsp" %>
<%@ include file="/inc/loginCheck.jsp" %>
<%@ include file="/inc/courseCheck.jsp" %>
<%
  request.setCharacterEncoding("UTF-8");
  String ctx = request.getContextPath();
  if (!"POST".equals(request.getMethod())) {
    Web.go(conn, response, ctx + "/main.jsp");
    return;
  }
  int marketId = Access.toInt(request.getParameter("marketId"), 0);
  int optionId = Access.toInt(request.getParameter("optionId"), 0);
  String sharesStr = request.getParameter("shares");
  String memo = request.getParameter("memo");
  String back = ctx + "/market/view.jsp?id=" + marketId;
  // 서버 측 검사 (수량 1~50 정수, 메모 100자 이하)
  if (optionId == 0) {
    Web.go(conn, response, back + "&error=valid.option");
    return;
  }
  if (!Validator.shares(sharesStr)) {
    Web.go(conn, response, back + "&error=valid.shares");
    return;
  }
  if (!Validator.memo(memo)) {
    Web.go(conn, response, back + "&error=valid.memo");
    return;
  }
  int shares = Integer.parseInt(sharesStr);
  try {
    // 포인트가 오가는 곳: 트랜잭션과 FOR UPDATE 는 MarketState.buy() 안에 있다
    MarketState.buy(conn, loginId, marketId, optionId, shares, memo);
  } catch (TradeException e) {
    Web.go(conn, response, back + "&error=" + e.getCode());
    return;
  }
  // 다음 예측 폼의 기본 수량 (30일)
  Cookie c = new Cookie("lastShares", String.valueOf(shares));
  c.setMaxAge(60 * 60 * 24 * 30);
  c.setPath(ctx);
  response.addCookie(c);
  Web.go(conn, response, back + "&msg=traded");
%>
