<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8"
    errorPage="/error/error.jsp" %>
<%@ page import="java.sql.*, examodds.util.*" %>
<%@ include file="/inc/dbconn.jsp" %>
<%@ include file="/inc/loginCheck.jsp" %>
<%
  request.setCharacterEncoding("UTF-8");
  String ctx = request.getContextPath();
  String back = ctx + "/course/list.jsp";
  String code = request.getParameter("inviteCode");
  code = code == null ? "" : code.trim().toUpperCase();
  if (!Validator.inviteCode(code)) {
    Web.go(conn, response, Web.withParam(back, "error", "valid.inviteCode"));
    return;
  }
  PreparedStatement ps =
      conn.prepareStatement(
          "SELECT course_id FROM course WHERE invite_code=?");
  ps.setString(1, code);
  ResultSet rs = ps.executeQuery();
  if (!rs.next()) {
    rs.close();
    ps.close();
    Web.go(conn, response, Web.withParam(back, "error", "bad_code"));
    return;
  }
  int cid = rs.getInt(1);
  rs.close();
  ps.close();
  try {
    // 포인트 1,000P 는 enrollment.points 의 DEFAULT 로 들어간다
    PreparedStatement ins =
        conn.prepareStatement(
            "INSERT INTO enrollment(member_id, course_id) VALUES(?,?)");
    ins.setString(1, loginId);
    ins.setInt(2, cid);
    ins.executeUpdate();
    ins.close();
  } catch (SQLIntegrityConstraintViolationException dup) {
    // PK(member_id, course_id) 중복
    Web.go(conn, response, Web.withParam(back, "error", "already_joined"));
    return;
  }
  session.setAttribute("courseId", cid);
  Web.go(conn, response,
      ctx + "/course/home.jsp?courseId=" + cid + "&msg=joined");
%>
