<%@ page contentType="image/jpeg" %>
<%@ page import="java.io.File" %>
<%@ page import="java.io.FileInputStream" %>
<%@ page import="java.io.OutputStream" %>
<%@ page import="careshare.share.ItemMgr" %>
<%@ page import="careshare.common.UploadFileBean" %>
<%@ page import="careshare.common.UploadPath" %>

<%
	String itemNoStr = request.getParameter("item_no");

	if (itemNoStr == null || itemNoStr.trim().equals("")) {
	    response.sendError(HttpServletResponse.SC_NOT_FOUND);
	    return;
	}

	int itemNo = 0;

	try {
	    itemNo = Integer.parseInt(itemNoStr);
	} catch (NumberFormatException e) {
	    response.sendError(HttpServletResponse.SC_NOT_FOUND);
	    return;
	}

	ItemMgr imgr = new ItemMgr();
	UploadFileBean fileBean = imgr.getItemFile(itemNo);

	if (fileBean == null) {
	    response.sendError(HttpServletResponse.SC_NOT_FOUND);
	    return;
	}

	File file = new File(UploadPath.ITEM, fileBean.getSavedName());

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

	    /* same as community/boardImage.jsp : clear the text buffer before getOutputStream()
	       (prevents IllegalStateException in the server log) */
	    out.clear();
	    out = pageContext.pushBody();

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