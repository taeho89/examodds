<%@ page pageEncoding="UTF-8" %>
<%
  // 로그인하지 않은 사용자는 로그인 페이지로 보낸다
  String loginId = (String) session.getAttribute("loginId");
  if (loginId == null) {
    response.sendRedirect(
        request.getContextPath()
            + "/member/login.jsp?error=need_login");
    return;
  }
  String loginName = (String) session.getAttribute("loginName");
  String loginRole = (String) session.getAttribute("loginRole");
%>
