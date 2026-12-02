<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8"
    errorPage="/error/error.jsp" %>
<%@ include file="/inc/i18n.jsp" %>
<%
  if (session.getAttribute("loginId") != null) {
    response.sendRedirect(ctx + "/main.jsp");
    return;
  }
%>
<jsp:include page="/inc/header.jsp">
  <jsp:param name="title" value="menu.join" />
</jsp:include>
<section class="narrow">
  <h1><fmt:message key="menu.join" /></h1>
  <form id="joinForm" action="join_process.jsp" method="post"
      onsubmit="return validateJoin(this)" novalidate>
    <label class="field"><span><fmt:message key="member.id" /></span>
      <input type="text" name="id" maxlength="12" autocomplete="username"
          autofocus>
      <small><fmt:message key="member.idHelp" /></small></label>
    <label class="field"><span><fmt:message key="member.password" /></span>
      <input type="password" name="password" maxlength="20"
          autocomplete="new-password">
      <small><fmt:message key="member.passwordHelp" /></small></label>
    <label class="field"><span><fmt:message key="member.passwordConfirm"
        /></span>
      <input type="password" name="passwordConfirm" maxlength="20"
          autocomplete="new-password"></label>
    <label class="field"><span><fmt:message key="member.name" /></span>
      <input type="text" name="name" maxlength="30"></label>
    <label class="field"><span><fmt:message key="member.email" /></span>
      <input type="email" name="email" maxlength="100"></label>
    <button type="submit" class="btn primary"><fmt:message key="menu.join"
        /></button>
  </form>
  <p class="aside">
    <fmt:message key="member.haveAccount" />
    <a href="login.jsp"><fmt:message key="menu.login" /></a>
  </p>
</section>
<script>

  const MSG = {
    id: "<fmt:message key='valid.id' />",
    password: "<fmt:message key='valid.password' />",
    passwordConfirm: "<fmt:message key='valid.passwordConfirm' />",
    name: "<fmt:message key='valid.name' />",
    email: "<fmt:message key='valid.email' />"
  };

</script>
<script src="<%= ctx %>/resources/js/validation.js"></script>
<%@ include file="/inc/footer.jsp" %>
