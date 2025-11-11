<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*" %>
<%@ page import="java.util.regex.Pattern" %>
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <title>Student List</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 20px; background-color: #f5f5f5; }
        h1 { color: #333; }
        .message { padding: 10px; margin-bottom: 20px; border-radius: 5px; display:flex; gap:8px; align-items:center; }
        .success { background-color: #d4edda; color: #155724; border: 1px solid #c3e6cb; }
        .error { background-color: #f8d7da; color: #721c24; border: 1px solid #f5c6cb; }
        .btn { display: inline-block; padding: 10px 20px; margin-bottom: 20px; background-color: #007bff; color: white; text-decoration: none; border-radius: 5px; }

        .table-responsive { overflow-x: auto; background:#fff; border-radius:6px; }
        table { width: 100%; border-collapse: collapse; background-color: white; }
        th { background-color: #007bff; color: white; padding: 12px; text-align: left; }
        td { padding: 10px; border-bottom: 1px solid #ddd; }
        tr:hover { background-color: #f8f9fa; }
        .action-link { color: #007bff; text-decoration: none; margin-right: 10px; }
        .delete-link { color: #dc3545; }

        form { margin-bottom: 20px; background-color: #fff; padding: 15px; border-radius: 5px; border: 1px solid #ddd; display: flex; align-items: center; gap:10px; flex-wrap:wrap; }
        form input[type="text"] { padding: 8px; width: 300px; border: 1px solid #ccc; border-radius: 4px; }
        form button { padding: 8px 15px; background-color: #28a745; color: white; border: none; border-radius: 4px; cursor: pointer; }
        form a { text-decoration: none; color: #6c757d; }

        .highlight { background-color: #fff3cd; font-weight: bold; color: #664d03; border-radius: 3px; padding: 1px 3px; }

        .pagination { margin-top: 16px; display:flex; gap:8px; flex-wrap:wrap; align-items:center; }
        .pagination a, .pagination strong { padding:6px 10px; border-radius:4px; border:1px solid #ddd; background:#fff; text-decoration:none; color:#333; }
        .pagination strong { background:#007bff; color:#fff; border-color:#007bff; }

        @media (max-width: 768px) {
            table { font-size: 12px; }
            th, td { padding: 8px; }
            form input[type="text"] { width: 100%; }
        }
    </style>
</head>
<body>
    <h1>📚 Student Management System</h1>

    <% if (request.getParameter("message") != null) { %>
        <div class="message success">✅ <span><%= request.getParameter("message") %></span></div>
    <% } %>
    <% if (request.getParameter("error") != null) { %>
        <div class="message error">✗ <span><%= request.getParameter("error") %></span></div>
    <% } %>

    <form action="list_students.jsp" method="GET">
        <input type="text" name="keyword" placeholder="Search by name or code..."
               value="<%= request.getParameter("keyword") != null ? request.getParameter("keyword") : "" %>">
        <button type="submit">Search</button>
        <a href="list_students.jsp">Clear</a>
    </form>

    <a href="add_student.jsp" class="btn">➕ Add New Student</a>

    <div class="table-responsive">
    <table>
        <thead>
            <tr>
                <th>ID</th>
                <th>Student Code</th>
                <th>Full Name</th>
                <th>Email</th>
                <th>Major</th>
                <th>Created At</th>
                <th>Actions</th>
            </tr>
        </thead>
        <tbody>
<%
    Connection conn = null;
    PreparedStatement pstmt = null;
    PreparedStatement countStmt = null;
    ResultSet rs = null;
    ResultSet countRs = null;

    String keyword = request.getParameter("keyword");
    String pageParam = request.getParameter("page");

    int currentPage = 1;
    try {
        if (pageParam != null) currentPage = Math.max(1, Integer.parseInt(pageParam));
    } catch (NumberFormatException ignore) { currentPage = 1; }

    int recordsPerPage = 10;
    int offset = (currentPage - 1) * recordsPerPage;

    int totalRecords = 0;
    int totalPages = 1;

    try {
        Class.forName("com.mysql.cj.jdbc.Driver");
        conn = DriverManager.getConnection(
            "jdbc:mysql://localhost:3306/student_management",
            "root",
            "1234567"
        );

        // ---- COUNT tổng bản ghi (theo keyword nếu có) ----
        if (keyword != null && !keyword.trim().isEmpty()) {
            String countSql = "SELECT COUNT(*) FROM students WHERE full_name LIKE ? OR student_code LIKE ?";
            countStmt = conn.prepareStatement(countSql);
            countStmt.setString(1, "%" + keyword + "%");
            countStmt.setString(2, "%" + keyword + "%");
        } else {
            String countSql = "SELECT COUNT(*) FROM students";
            countStmt = conn.prepareStatement(countSql);
        }
        countRs = countStmt.executeQuery();
        if (countRs.next()) totalRecords = countRs.getInt(1);
        totalPages = (int) Math.ceil((double) totalRecords / recordsPerPage);
        if (totalPages == 0) totalPages = 1;
        if (currentPage > totalPages) { currentPage = totalPages; offset = (currentPage - 1) * recordsPerPage; }

        // ---- Query dữ liệu với LIMIT/OFFSET ----
        if (keyword != null && !keyword.trim().isEmpty()) {
            String sql = "SELECT * FROM students WHERE full_name LIKE ? OR student_code LIKE ? " +
                         "ORDER BY id DESC LIMIT ? OFFSET ?";
            pstmt = conn.prepareStatement(sql);
            pstmt.setString(1, "%" + keyword + "%");
            pstmt.setString(2, "%" + keyword + "%");
            pstmt.setInt(3, recordsPerPage);
            pstmt.setInt(4, offset);
        } else {
            String sql = "SELECT * FROM students ORDER BY id DESC LIMIT ? OFFSET ?";
            pstmt = conn.prepareStatement(sql);
            pstmt.setInt(1, recordsPerPage);
            pstmt.setInt(2, offset);
        }

        rs = pstmt.executeQuery();

        boolean found = false;
        while (rs.next()) {
            found = true;
            int id = rs.getInt("id");
            String studentCode = rs.getString("student_code");
            String fullName = rs.getString("full_name");
            String email = rs.getString("email");
            String major = rs.getString("major");
            Timestamp createdAt = rs.getTimestamp("created_at");

            String displayCode = studentCode;
            String displayName = fullName;

            if (keyword != null && !keyword.trim().isEmpty()) {
                String highlightPattern = "(?i)" + Pattern.quote(keyword);
                String highlightReplacement = "<span class='highlight'>$0</span>"; // (fix lỗi dấu '=')
                if (displayCode != null)  displayCode = displayCode.replaceAll(highlightPattern, highlightReplacement);
                if (displayName != null) displayName = displayName.replaceAll(highlightPattern, highlightReplacement);
            }
%>
            <tr>
                <td><%= id %></td>
                <td><%= displayCode %></td>
                <td><%= displayName %></td>
                <td><%= (email != null && !email.isEmpty()) ? email : "N/A" %></td>
                <td><%= (major != null && !major.isEmpty()) ? major : "N/A" %></td>
                <td><%= createdAt %></td>
                <td>
                    <a href="edit_student.jsp?id=<%= id %>" class="action-link">✏️ Edit</a>
                    <a href="delete_student.jsp?id=<%= id %>"
                       class="action-link delete-link"
                       onclick="return confirm('Are you sure?')">🗑️ Delete</a>
                </td>
            </tr>
<%
        }

        if (!found) {
            out.println("<tr><td colspan='7' style='text-align:center;'>No students found.</td></tr>");
        }

    } catch (ClassNotFoundException e) {
        out.println("<tr><td colspan='7'>Error: JDBC Driver not found!</td></tr>");
        e.printStackTrace();
    } catch (SQLException e) {
        out.println("<tr><td colspan='7'>Database Error: " + e.getMessage() + "</td></tr>");
        e.printStackTrace();
    } finally {
        try {
            if (rs != null) rs.close();
            if (pstmt != null) pstmt.close();
            if (countRs != null) countRs.close();
            if (countStmt != null) countStmt.close();
            if (conn != null) conn.close();
        } catch (SQLException e) { e.printStackTrace(); }
    }
%>
        </tbody>
    </table>
    </div>

    <!-- Pagination -->
    <div class="pagination">
        <%
            String baseUrl = "list_students.jsp";
            String kwParam = (keyword != null && !keyword.trim().isEmpty()) ? ("&keyword=" + java.net.URLEncoder.encode(keyword, "UTF-8")) : "";
            if (currentPage > 1) {
        %>
            <a href="<%= baseUrl %>?page=<%= currentPage - 1 %><%= kwParam %>">Previous</a>
        <% } %>

        <% for (int i = 1; i <= totalPages; i++) { %>
            <% if (i == currentPage) { %>
                <strong><%= i %></strong>
            <% } else { %>
                <a href="<%= baseUrl %>?page=<%= i %><%= kwParam %>"><%= i %></a>
            <% } %>
        <% } %>

        <% if (currentPage < totalPages) { %>
            <a href="<%= baseUrl %>?page=<%= currentPage + 1 %><%= kwParam %>">Next</a>
        <% } %>
    </div>

    <!-- Auto-hide messages -->
    <script>
        setTimeout(function() {
            document.querySelectorAll('.message').forEach(function(msg){ msg.style.display='none'; });
        }, 3000);
    </script>
</body>
</html>
