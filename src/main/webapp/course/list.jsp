<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8"
    errorPage="/error/error.jsp" %>
<%@ page import="java.sql.*, examodds.util.*" %>
<%@ include file="/inc/i18n.jsp" %>
<%@ include file="/inc/dbconn.jsp" %>
<%@ include file="/inc/loginCheck.jsp" %>
<jsp:include page="/inc/header.jsp">
  <jsp:param name="title" value="menu.courses" />
  <jsp:param name="nav" value="courses" />
</jsp:include>
<h1><fmt:message key="menu.courses" /></h1>
<%
  PreparedStatement ps =
      conn.prepareStatement(
          "SELECT c.course_id, c.name, c.semester, en.points, "
              + "(SELECT COUNT(*) FROM enrollment x WHERE "
              + "x.course_id=c.course_id) AS members "
              + "FROM enrollment en JOIN course c ON "
              + "c.course_id=en.course_id WHERE en.member_id=? ORDER BY "
              + "en.joined_at");
  ps.setString(1, loginId);
  ResultSet rs = ps.executeQuery();
  boolean any = false;
%>
<table class="tbl">
  <thead>
    <tr>
      <th><fmt:message key="course.name" /></th>
      <th><fmt:message key="course.semester" /></th>
      <th class="r"><fmt:message key="course.members" /></th>
      <th class="r"><fmt:message key="course.points" /></th>
    </tr>
  </thead>
  <tbody>
    <%
      while (rs.next()) {
        any = true;
    %>
      <tr>
        <td>
          <a class="strong"
              href="home.jsp?courseId=<%= rs.getInt("course_id") %>"><%= Validator.escapeHtml(rs.getString("name")) %></a>
        </td>
        <td><%= rs.getString("semester") %></td>
        <td class="r num"><%= rs.getInt("members") %></td>
        <td class="r num"><fmt:formatNumber value='<%= rs.getLong("points") %>'
            />P</td>
      </tr>
      <%
        }
        rs.close();
        ps.close();
      %>
  </tbody>
</table>
<% if (!any) { %>
  <p class="empty"><fmt:message key="main.noCourse" /></p>
<% } %>
<section class="block narrow-left">
  <h2><fmt:message key="course.joinTitle" /></h2>
  <form action="join_process.jsp" method="post"
      onsubmit="return validateInvite(this)" class="inline-form">
    <label class="field"><span><fmt:message key="course.inviteCode" /></span>
      <input type="text" name="inviteCode" maxlength="6" placeholder="JSP262"
          autocomplete="off" style="text-transform:uppercase"></label>
    <button type="submit" class="btn primary"><fmt:message key="course.join"
        /></button>
  </form>
  <p class="hint"><fmt:message key="course.joinHelp" /></p>
</section>
<script>const MSG = { inviteCode: "<fmt:message key='valid.inviteCode' />" };</script>
<script src="<%= ctx %>/resources/js/validation.js"></script>
<% conn.close(); %>
<%@ include file="/inc/footer.jsp" %>
