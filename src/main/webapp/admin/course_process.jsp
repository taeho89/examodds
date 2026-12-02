<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8"
    errorPage="/error/error.jsp" %>
<%@ page import="java.sql.*, java.util.*, examodds.util.*" %>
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
  String name =
      request.getParameter(
          "name") == null ? "" : request.getParameter("name").trim();
  String sem =
      request.getParameter(
          "semester") == null ? "" : request.getParameter("semester").trim();
  if (name.length() < 2 || name.length() > 60 || sem.length() < 1
      || sem.length() > 10) {
    Web.go(conn, response, back + "?error=valid.course");
    return;
  }
  // 초대 코드: 영문 대문자 + 숫자 6자 랜덤. UNIQUE 위반이면 다시 만든다.
  String chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
  Random rnd = new java.security.SecureRandom();
  for (int attempt = 0; attempt < 20; attempt++) {
    StringBuilder sb = new StringBuilder();
    for (int i = 0; i < 6; i++) {
      sb.append(chars.charAt(rnd.nextInt(chars.length())));
    }
    try {
      PreparedStatement ps =
          conn.prepareStatement(
              "INSERT INTO course(name, semester, invite_code) VALUES(?,?,?)");
      ps.setString(1, name);
      ps.setString(2, sem);
      ps.setString(3, sb.toString());
      ps.executeUpdate();
      ps.close();
      Web.go(conn, response, back + "?msg=course_created");
      return;
    } catch (SQLIntegrityConstraintViolationException dup) {
      // 코드 중복: 재생성
    }
  }
  Web.go(conn, response, back + "?error=unknown");
%>
