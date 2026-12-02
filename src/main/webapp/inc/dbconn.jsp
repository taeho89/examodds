<%@ page pageEncoding="UTF-8" %>
<%@ page import="java.sql.*" %>
<%
  // 강의 방식 그대로 JSP 에서 직접 연결한다 (예제 16-1). 연결은 각 페이지 끝의 conn.close() 또는 Web.go() 에서 닫는다.
  Connection conn = null;
  String dbUrl =
      "jdbc:mysql://localhost:3306/ExamOddsDB?serverTimezone=Asia/Seoul&characterEncoding=UTF-8";
  String dbUser = "root";
  String dbPass = "1234";
  // 본인 MySQL 비밀번호로 수정
  Class.forName("com.mysql.cj.jdbc.Driver");
  conn = DriverManager.getConnection(dbUrl, dbUser, dbPass);
%>
