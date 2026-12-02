<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8"
    errorPage="/error/error.jsp" %>
<%
  // 세션은 비우지만 lang·saveId 쿠키는 남는다 (세션과 쿠키의 수명 차이)
  session.invalidate();
  response.sendRedirect(request.getContextPath() + "/main.jsp?msg=logout");
%>
