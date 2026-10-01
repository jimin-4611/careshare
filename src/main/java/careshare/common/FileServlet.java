package careshare.common;

import java.io.File;
import java.io.IOException;
import java.nio.file.Files;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 업로드 폴더(웹 경로 밖)의 파일을 내려주는 서블릿.
 *
 *   /file?kind=PROFILE&name=저장파일명    돌보미 프로필 사진 — 누구나 볼 수 있다
 *                                        업로드 폴더에 없으면 webapp/img/profile(시연용)에서도 찾는다
 *   /file?kind=CERT&name=저장파일명       자격증 사본 — 관리자(ADMIN)만 볼 수 있다
 *
 * 폴더는 UploadPath 가 정한다. 저장 파일명에 경로 문자가 들어 있으면 폴더 밖 파일을
 * 읽으려는 것이므로 막는다. 지금은 두 종류만 열어 두고, 다른 종류는 그 쪽 담당자가 이어 붙인다.
 */
@WebServlet("/file")
public class FileServlet extends HttpServlet {
	private static final long serialVersionUID = 1L;

	protected void doGet(HttpServletRequest request, HttpServletResponse response)
		throws ServletException, IOException {

		String kind = request.getParameter("kind");
		String name = request.getParameter("name");

		if (name == null || name.length() == 0 || name.contains("/") || name.contains("\\") || name.contains("..")) {
			response.sendError(HttpServletResponse.SC_BAD_REQUEST);
			return;
		}
		if (!"PROFILE".equals(kind) && !"CERT".equals(kind)) {
			response.sendError(HttpServletResponse.SC_BAD_REQUEST);
			return;
		}
		if ("CERT".equals(kind)) {
			String type = (request.getSession(false) == null) ? null
			            : (String) request.getSession(false).getAttribute("typeKey");
			if (!"ADMIN".equals(type)) {
				response.sendError(HttpServletResponse.SC_FORBIDDEN);
				return;
			}
		}

		File f = new File(UploadPath.of(kind), name);
		if (!f.isFile() && "PROFILE".equals(kind)) {
			/* 시연용 사진은 git 으로 배포되는 webapp/img/profile 에 들어 있다 */
			String demoDir = getServletContext().getRealPath("/img/profile");
			if (demoDir != null) f = new File(demoDir, name);
		}
		if (!f.isFile()) {
			response.sendError(HttpServletResponse.SC_NOT_FOUND);
			return;
		}

		String lower = name.toLowerCase();
		String mime = "application/octet-stream";
		if (lower.endsWith(".jpg") || lower.endsWith(".jpeg")) mime = "image/jpeg";
		else if (lower.endsWith(".png"))  mime = "image/png";
		else if (lower.endsWith(".gif"))  mime = "image/gif";
		else if (lower.endsWith(".webp")) mime = "image/webp";
		else if (lower.endsWith(".pdf"))  mime = "application/pdf";

		response.setContentType(mime);
		response.setContentLengthLong(f.length());
		Files.copy(f.toPath(), response.getOutputStream());
	}
}
