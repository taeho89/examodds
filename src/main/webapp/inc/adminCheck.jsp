<%@ page pageEncoding="UTF-8" %>
<%
  // 관리자가 아니면 main.jsp 로 (loginCheck.jsp 다음에 포함한다)
  if (!"ADMIN".equals(loginRole)) {
    response.sendRedirect(request.getContextPath() + "/main.jsp?error=forbidden");
    return;
  }
%>
