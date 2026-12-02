<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8"
    errorPage="/error/error.jsp" %>
<%@ page import="java.sql.*, java.time.*, examodds.util.*" %>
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
  String action = request.getParameter("action");
  LocalDateTime at = null;
  try {
    String s = request.getParameter("examAt");
    at = LocalDateTime.parse(s.length() == 16 ? s + ":00" : s);
  } catch (Exception e) {
    at = null;
  }
  if (at == null) {
    Web.go(conn, response, back + "?error=valid.examAt");
    return;
  }
  String atSql = at.toLocalDate()
      + " "
      + String.format("%02d:%02d:00", at.getHour(), at.getMinute());
  if ("create".equals(action)) {
    int courseId = Access.toInt(request.getParameter("courseId"), 0);
    String title =
        request.getParameter(
            "title") == null ? "" : request.getParameter("title").trim();
    if (title.isEmpty() || title.length() > 60 || courseId == 0) {
      Web.go(conn, response, back + "?error=valid.exam");
      return;
    }
    if (!at.isAfter(LocalDateTime.now(ZoneId.of("Asia/Seoul")).plusHours(1))) {
      Web.go(conn, response, back + "?error=valid.examAt");
      return;
    }
    // 시험을 만들면 수강생 전원에게 500P (앞 시험에서 잃은 학생도 다음 시험에 참여할 수 있게). 첫 시험은 가입 포인트만.
    conn.setAutoCommit(false);
    try {
      PreparedStatement cnt =
          conn.prepareStatement(
              "SELECT COUNT(*) FROM exam WHERE course_id=?");
      cnt.setInt(1, courseId);
      ResultSet rc = cnt.executeQuery();
      rc.next();
      boolean first = rc.getInt(1) == 0;
      rc.close();
      cnt.close();
      PreparedStatement ins =
          conn.prepareStatement(
              "INSERT INTO exam(course_id, title, exam_at) VALUES(?,?,?)");
      ins.setInt(1, courseId);
      ins.setString(2, title);
      ins.setString(3, atSql);
      ins.executeUpdate();
      ins.close();
      if (!first) {
        PreparedStatement bonus =
            conn.prepareStatement(
                "UPDATE enrollment SET points = points + 500 WHERE course_id "
                    + "= ?");
        bonus.setInt(1, courseId);
        bonus.executeUpdate();
        bonus.close();
      }
      conn.commit();
    } catch (SQLException ex) {
      conn.rollback();
      throw ex;
    }
    Web.go(conn, response, back + "?msg=exam_created");
    return;
  }
  if ("update".equals(action)) {
    int examId = Access.toInt(request.getParameter("examId"), 0);
    // 이미 열린 시장의 마감 시각이 새 시험 시각보다 늦으면 안 된다 (마감은 시험 시작 전이어야 한다)
    PreparedStatement chk =
        conn.prepareStatement(
            "SELECT COUNT(*) FROM market WHERE exam_id=? AND close_at > ?");
    chk.setInt(1, examId);
    chk.setString(2, atSql);
    ResultSet rc = chk.executeQuery();
    rc.next();
    int late = rc.getInt(1);
    rc.close();
    chk.close();
    if (late > 0) {
      Web.go(conn, response, back + "?error=exam_before_close");
      return;
    }
    PreparedStatement up =
        conn.prepareStatement(
            "UPDATE exam SET exam_at=? WHERE exam_id=?");
    up.setString(1, atSql);
    up.setInt(2, examId);
    up.executeUpdate();
    up.close();
    Web.go(conn, response, back + "?msg=exam_updated");
    return;
  }
  Web.go(conn, response, back + "?error=bad_request");
%>
