<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8"
    isErrorPage="true" %>
<%@ include file="/inc/i18n.jsp" %>
<%
  response.setStatus(500);
  // 오류는 서버 로그에 남기고, 화면에는 일반 안내만 보여 준다
  if (exception != null) {
    application.log("[examodds] " + request.getRequestURI(), exception);
  }
%>
<jsp:include page="/inc/header.jsp">
  <jsp:param name="title" value="error.title" />
</jsp:include>
<section class="narrow">
  <h1><fmt:message key="error.title" /></h1>
  <p><fmt:message key="error.body" /></p>
  <% if (exception != null) { %>
    <p class="hint code"><%= examodds.util.Validator.escapeHtml(exception.getClass().getSimpleName()) %></p>
  <% } %>
  <p>
    <a class="btn" href="<%= ctx %>/main.jsp"><fmt:message key="error.home"
        /></a>
  </p>
</section>
<%@ include file="/inc/footer.jsp" %>
