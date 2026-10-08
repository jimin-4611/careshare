package careshare.care;

import java.io.File;
import java.io.IOException;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;

import careshare.common.UploadPath;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

/**
 * 대화방에 첨부한 파일을 내려주는 서블릿.   담당 : 케어 ②
 *
 *   /care/chatFile?file_no=번호            그림 · PDF 는 브라우저에서 바로 보이고, 그 밖의 문서는 내려받는다
 *   /care/chatFile?file_no=번호&dl=1       무엇이든 내려받기로 준다
 *
 * 첨부 파일은 웹으로 직접 열리지 않는 폴더(UploadPath.CHAT)에 있고, 이 서블릿만 읽는다.
 * 그 대화방(연결)의 두 사람 — 요청서를 쓴 보호자와 그 돌보미 — 만 받을 수 있다.
 * 파일 번호로 업로드 기록(upload_file, use_kind = CHAT)을 찾고, 그 기록이 붙은 메시지의 대화방 당사자인지 DB 에서 다시 확인한다.
 */
@WebServlet("/care/chatFile")
public class ChatFileServlet extends HttpServlet {
	private static final long serialVersionUID = 1L;

	protected void doGet(HttpServletRequest request, HttpServletResponse response)
		throws ServletException, IOException {

		HttpSession session = request.getSession(false);
		String myId = (session == null) ? null : (String) session.getAttribute("idKey");
		if (myId == null) {
			response.sendError(HttpServletResponse.SC_UNAUTHORIZED);
			return;
		}

		int fileNo = 0;
		try { fileNo = Integer.parseInt(request.getParameter("file_no")); } catch (Exception e) {}
		String[] info = (fileNo == 0) ? null : new ChatMgr().getChatFile(fileNo, myId);   // 당사자가 아니면 null
		if (info == null) {
			response.sendError(HttpServletResponse.SC_NOT_FOUND);
			return;
		}

		String origin = info[0], saved = info[1];
		if (saved == null || saved.contains("/") || saved.contains("\\") || saved.contains("..")) {
			response.sendError(HttpServletResponse.SC_BAD_REQUEST);
			return;
		}
		File f = new File(UploadPath.CHAT, saved);
		if (!f.isFile()) {
			response.sendError(HttpServletResponse.SC_NOT_FOUND);
			return;
		}

		String ext = UploadPath.ext(origin);
		String mime = "application/octet-stream";
		if (ext.equals("jpg") || ext.equals("jpeg")) mime = "image/jpeg";
		else if (ext.equals("png"))  mime = "image/png";
		else if (ext.equals("gif"))  mime = "image/gif";
		else if (ext.equals("webp")) mime = "image/webp";
		else if (ext.equals("pdf"))  mime = "application/pdf";
		else if (ext.equals("txt"))  mime = "text/plain; charset=UTF-8";

		boolean inline = (UploadPath.isImage(origin) || ext.equals("pdf")) && !"1".equals(request.getParameter("dl"));
		String encoded = URLEncoder.encode(origin, StandardCharsets.UTF_8).replace("+", "%20");

		response.setContentType(mime);
		response.setHeader("X-Content-Type-Options", "nosniff");                 // 올린 파일을 다른 종류로 추측해 실행하지 못하게 한다
		response.setHeader("Cache-Control", "private, max-age=3600");
		response.setHeader("Content-Disposition", (inline ? "inline" : "attachment") + "; filename*=UTF-8''" + encoded);
		response.setContentLengthLong(f.length());
		Files.copy(f.toPath(), response.getOutputStream());
	}
}
