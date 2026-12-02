<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8"
    isErrorPage="true" %>
<%@ include file="/inc/i18n.jsp" %>
<% response.setStatus(404); %>
<jsp:include page="/inc/header.jsp">
  <jsp:param name="title" value="error.notFoundTitle" />
</jsp:include>
<section class="narrow">
  <h1>404</h1>
  <p><fmt:message key="error.notFoundBody" /></p>
  <p>
    <a class="btn" href="<%= ctx %>/main.jsp"><fmt:message key="error.home"
        /></a>
  </p>
</section>
<%@ include file="/inc/footer.jsp" %>
