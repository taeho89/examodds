<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8"
    errorPage="/error/error.jsp" %>
<%@ page import="java.sql.*, examodds.util.*" %>
<%@ include file="/inc/dbconn.jsp" %>
<jsp:useBean id="member" class="examodds.dto.Member" scope="request" />
<jsp:setProperty name="member" property="*" />
<%
  request.setCharacterEncoding("UTF-8");
  String ctx = request.getContextPath();
  String back = ctx + "/member/join.jsp";
  // 서버 측 검사가 실제 방어선이다 (JS 는 우회 가능)
  String err = null;
  if (!Validator.id(member.getId())) err = "valid.id";
  else if (!Validator.password(member.getPassword())) err = "valid.password";
  else if (member.getPassword() == null
      || !member.getPassword().equals(member.getPasswordConfirm())) {
    err = "valid.passwordConfirm";
  }
  else if (!Validator.name(member.getName())) err = "valid.name";
  else if (!Validator.email(member.getEmail())) err = "valid.email";
  if (err != null) {
    Web.go(conn, response, Web.withParam(back, "error", err));
    return;
  }
  // 아이디 중복 확인
  PreparedStatement chk =
      conn.prepareStatement(
          "SELECT 1 FROM member WHERE id=?");
  chk.setString(1, member.getId());
  ResultSet cr = chk.executeQuery();
  boolean dup = cr.next();
  cr.close();
  chk.close();
  if (dup) {
    Web.go(conn, response, Web.withParam(back, "error", "id_taken"));
    return;
  }
  PreparedStatement ps =
      conn.prepareStatement(
          "INSERT INTO member(id, password, name, email) VALUES(?,?,?,?)");
  ps.setString(1, member.getId());
  ps.setString(2, PasswordUtil.sha256(member.getPassword()));
  ps.setString(3, member.getName().trim());
  ps.setString(4, member.getEmail());
  ps.executeUpdate();
  ps.close();
  Web.go(conn, response, ctx + "/member/login.jsp?msg=join_ok");
%>
