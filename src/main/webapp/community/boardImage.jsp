<%@ page contentType="image/jpeg" %>
<%@ page import="java.io.File" %>
<%@ page import="java.io.FileInputStream" %>
<%@ page import="java.io.OutputStream" %>
<%@ page import="careshare.community.BoardBean" %>
<%@ page import="careshare.community.BoardMgr" %>
<%@ page import="careshare.common.UploadFileBean" %>
<%@ page import="careshare.common.UploadPath" %>

<%
	String fileNoStr = request.getParameter("file_no");

	if (fileNoStr == null || fileNoStr.trim().equals("")) {
	    response.sendError(HttpServletResponse.SC_NOT_FOUND);
	    return;
	}

	int fileNo = 0;

	try {
	    fileNo = Integer.parseInt(fileNoStr);
	} catch (NumberFormatException e) {
	    response.sendError(HttpServletResponse.SC_NOT_FOUND);
	    return;
	}

	BoardMgr bmgr = new BoardMgr();
	UploadFileBean fileBean = bmgr.getBoardFile(fileNo);

	if (fileBean == null) {
	    response.sendError(HttpServletResponse.SC_NOT_FOUND);
	    return;
	}

	String memberId = (String)session.getAttribute("idKey");
	boolean adminViewer = "ADMIN".equals(session.getAttribute("typeKey"));
	BoardBean board = bmgr.getBoard(fileBean.getTargetNo(), memberId, adminViewer);

	if (board == null) {
	    response.sendError(HttpServletResponse.SC_NOT_FOUND);
	    return;
	}

	File file = new File(UploadPath.BOARD, fileBean.getSavedName());

	if (!file.exists() || !file.isFile()) {
	    response.sendError(HttpServletResponse.SC_NOT_FOUND);
	    return;
	}

	String fileName = fileBean.getSavedName().toLowerCase();

	if (fileName.endsWith(".png")) {
	    response.setContentType("image/png");
	} else if (fileName.endsWith(".gif")) {
	    response.setContentType("image/gif");
	} else if (fileName.endsWith(".webp")) {
	    response.setContentType("image/webp");
	} else {
	    response.setContentType("image/jpeg");
	}

	FileInputStream fis = null;

	try {
	    fis = new FileInputStream(file);

	    OutputStream os = response.getOutputStream();

	    byte[] buffer = new byte[8192];
	    int length;

	    while ((length = fis.read(buffer)) != -1) {
	        os.write(buffer, 0, length);
	    }

	    os.flush();

	} finally {
	    if (fis != null) {
	        fis.close();
	    }
	}
%>
