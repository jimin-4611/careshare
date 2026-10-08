package careshare.common;

/**
 * 업로드 파일 저장 경로.
 * 프로젝트 폴더 안(getRealPath)에 저장하면 서버를 다시 배포할 때 파일이 사라지므로
 * 프로젝트 밖 절대경로를 쓴다. 팀원 전원이 같은 경로를 만들어 두어야 한다.
 *
 * 자격증(CERT)은 웹으로 직접 열리면 안 되므로 반드시 FileServlet 을 거쳐 내려준다.
 */
public class UploadPath {

	public static final String ROOT    = "C:/careshare/upload";

	public static final String PRODUCT = ROOT + "/product";   // 제품 대표 사진
	public static final String ITEM    = ROOT + "/item";      // 실물 사진 (필수)
	public static final String RETURN  = ROOT + "/return";    // 반납 상태 사진
	public static final String PROFILE = ROOT + "/profile";   // 돌보미 프로필 사진
	public static final String CERT    = ROOT + "/cert";      // 자격증 사본 (관리자만)
	public static final String BOARD   = ROOT + "/board";     // 게시글 사진 (최대 3장)
	public static final String CHAT    = ROOT + "/chat";      // 대화방 첨부 파일 (그 대화방의 두 사람만 — ChatFileServlet 을 거쳐 내려준다)

	public static final int MAX_SIZE = 5 * 1024 * 1024;       // 파일 1개 최대 5MB

	/** use_kind 코드로 폴더를 찾는다 */
	public static String of(String useKind) {
		if ("PRODUCT".equals(useKind)) return PRODUCT;
		if ("ITEM".equals(useKind))    return ITEM;
		if ("RETURN".equals(useKind))  return RETURN;
		if ("PROFILE".equals(useKind)) return PROFILE;
		if ("CERT".equals(useKind))    return CERT;
		if ("CHAT".equals(useKind))    return CHAT;
		return BOARD;
	}

	/** 대화방에 첨부할 수 있는 파일 종류 (소문자 확장자). 실행 파일·스크립트·압축 파일은 받지 않는다 */
	public static final String[] CHAT_EXT = {"jpg", "jpeg", "png", "gif", "webp", "pdf", "doc", "docx", "hwp", "hwpx", "xls", "xlsx", "ppt", "pptx", "txt"};

	/** 파일 이름의 확장자(소문자). 없으면 빈 글자 */
	public static String ext(String name) {
		if (name == null) return "";
		int i = name.lastIndexOf('.');
		return (i < 0 || i == name.length() - 1) ? "" : name.substring(i + 1).toLowerCase();
	}

	/** 대화방에 첨부할 수 있는 종류인지 */
	public static boolean isChatExt(String name) {
		return java.util.Arrays.asList(CHAT_EXT).contains(ext(name));
	}

	/** 그림 파일인지 (대화방에서 미리보기로 보여 준다) */
	public static boolean isImage(String name) {
		return java.util.Arrays.asList("jpg", "jpeg", "png", "gif", "webp").contains(ext(name));
	}

	/** 저장 파일명 — 중복을 피해 앞에 시간값을 붙인다 */
	public static String savedName(String originName) {
		return System.currentTimeMillis() + "_" + originName;
	}
}
