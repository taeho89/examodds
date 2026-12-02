<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8"
    errorPage="/error/error.jsp" %>
<%@ include file="/inc/i18n.jsp" %>
<%
  if (session.getAttribute("loginId") != null) {
    response.sendRedirect(ctx + "/main.jsp");
    return;
  }
  // 아이디 저장 쿠키를 읽어 폼에 채운다
  String savedId = "";
  Cookie[] cks = request.getCookies();
  if (cks != null) {
    for (Cookie c : cks) if ("saveId".equals(c.getName())) savedId = c.getValue();
  }
%>
<jsp:include page="/inc/header.jsp">
  <jsp:param name="title" value="menu.login" />
</jsp:include>
<section class="narrow">
  <h1><fmt:message key="menu.login" /></h1>
  <form id="loginForm" action="login_process.jsp" method="post"
      onsubmit="return validateLogin(this)">
    <label class="field"><span><fmt:message key="member.id" /></span>
      <input type="text" name="id"
          value="<%= examodds.util.Validator.escapeHtml(savedId) %>"
          autocomplete="username" autofocus></label>
    <label class="field"><span><fmt:message key="member.password" /></span>
      <input type="password" name="password"
          autocomplete="current-password"></label>
    <label class="check"><input type="checkbox" name="saveId" value="1"
        <%= savedId.isEmpty() ? "" : "checked" %>>
      <fmt:message key="member.saveId" /></label>
    <button type="submit" class="btn primary"><fmt:message key="menu.login"
        /></button>
  </form>
  <p class="aside">
    <fmt:message key="member.noAccount" />
    <a href="join.jsp"><fmt:message key="menu.join" /></a>
  </p>
  <p class="hint"><fmt:message key="member.demoHint" /></p>
</section>
<script>const MSG = { idPw: "<fmt:message key='valid.loginRequired' />" };</script>
<script src="<%= ctx %>/resources/js/validation.js"></script>
<%@ include file="/inc/footer.jsp" %>
