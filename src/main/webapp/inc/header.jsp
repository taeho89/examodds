<%@ page pageEncoding="UTF-8" %>
<%@ page import="java.sql.*, java.util.*, examodds.util.*" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ include file="/inc/dbconn.jsp" %>
<%
  // jsp:include 로 포함된다. 파라미터: title(번들 키), nav(현재 메뉴)
  String ctx = request.getContextPath();
  String lang = (String) session.getAttribute("lang");
  if (lang == null) lang = "ko";
  ResourceBundle rb = Labels.bundle(lang);
  String hdrTitle = request.getParameter("title");
  String hdrNav = request.getParameter("nav");
  String hLoginId = (String) session.getAttribute("loginId");
  String hLoginName = (String) session.getAttribute("loginName");
  String hLoginRole = (String) session.getAttribute("loginRole");
  // 현재 과목과 포인트는 세션의 courseId 로 DB 에서 매번 읽는다 (포인트는 세션에 두지 않는다)
  String curCourseName = null;
  long curPoints = 0;
  int curCourseId = 0;
  Object sc = session.getAttribute("courseId");
  if (hLoginId != null && sc != null) {
    try (PreparedStatement ps = conn.prepareStatement("SELECT c.course_id, "
        + "c.name, en.points FROM enrollment en JOIN course c ON "
        + "c.course_id=en.course_id " + "WHERE en.member_id=? AND en.course_id=?")) {
      ps.setString(1, hLoginId);
      ps.setInt(2, (Integer) sc);
      try (ResultSet rs = ps.executeQuery()) {
        if (rs.next()) {
          curCourseId = rs.getInt(1);
          curCourseName = rs.getString(2);
          curPoints = rs.getLong(3);
        }
      }
    }
  }
  conn.close();
  // ?error=코드, ?msg=코드 를 번들 문구로 보여준다 (알 수 없는 코드는 일반 문구)
  String flashKind = null, flashText = null;
  String pe = request.getParameter("error"), pm = request.getParameter("msg");
  if (pe != null && pe.matches("[A-Za-z_.]{1,40}")) {
    flashKind = "error";
    if (rb.containsKey("error." + pe)) flashText = rb.getString("error." + pe);
    else if (pe.startsWith("valid.") && rb.containsKey(pe)) {
      flashText = rb.getString(pe);
    }
    else flashText = rb.getString("error.unknown");
  } else if (pm != null && pm.matches("[A-Za-z_]{1,40}")
      && rb.containsKey("msg." + pm)) {
    flashKind = "msg";
    flashText = rb.getString("msg." + pm);
  }
  String pageTitle =
      (hdrTitle != null && rb.containsKey(hdrTitle)) ? rb.getString(hdrTitle)
      + " · " : "";
%>
<!DOCTYPE html>
<html lang="<%= lang %>">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title><%= pageTitle %><%= rb.getString("site.title") %></title>
  <link rel="stylesheet" href="<%= ctx %>/resources/css/style.css">
</head>
<body>
<header class="top">
  <div class="wrap top-in">
    <a class="logo"
        href="<%= ctx %>/main.jsp"><%= rb.getString("site.title").equals("출제각") ? "출제<em>각</em>" : "Exam<em>Odds</em>" %></a>
    <nav class="nav">
      <% if (hLoginId != null) { %>
        <a href="<%= ctx %>/course/list.jsp"<%= "courses".equals(hdrNav) ? " class=\"on\"" : "" %>><%= rb.getString("menu.courses") %></a>
        <a href="<%= ctx %>/member/mypage.jsp"<%= "mypage".equals(hdrNav) ? " class=\"on\"" : "" %>><%= rb.getString("menu.mypage") %></a>
        <% if ("ADMIN".equals(hLoginRole)) { %>
          <a href="<%= ctx %>/admin/manage.jsp"<%= "admin".equals(hdrNav) ? " class=\"on\"" : "" %>><%= rb.getString("menu.admin") %></a>
        <% } %>
      <% } %>
    </nav>
    <div class="top-right">
      <% if (curCourseName != null) { %>
        <a class="wallet"
            href="<%= ctx %>/course/home.jsp?courseId=<%= curCourseId %>"
            title="<%= rb.getString("header.wallet") %>">
          <%= Validator.escapeHtml(curCourseName) %>
          <span class="num"><fmt:formatNumber value="<%= curPoints %>"
              />P</span>
        </a>
      <% } %>
      <% if (hLoginId != null) { %>
        <span class="who"><%= Validator.escapeHtml(hLoginName) %></span>
        <a href="<%= ctx %>/member/logout.jsp"><%= rb.getString("menu.logout") %></a>
      <% } else { %>
        <a href="<%= ctx %>/member/login.jsp"><%= rb.getString("menu.login") %></a>
        <a href="<%= ctx %>/member/join.jsp"><%= rb.getString("menu.join") %></a>
      <% } %>
      <span class="lang">
        <a href="<%= ctx %>/lang_process.jsp?lang=ko"<%= "ko".equals(lang) ? " class=\"on\"" : "" %>>한국어</a><a
            href="<%= ctx %>/lang_process.jsp?lang=en"<%= "en".equals(lang) ? " class=\"on\"" : "" %>>English</a>
      </span>
    </div>
  </div>
</header>
<% if (flashKind != null) { %>
  <div class="wrap">
    <p class="flash <%= flashKind %>"
        role="alert"><%= Validator.escapeHtml(flashText) %></p>
  </div>
<% } %>
<main class="wrap">
