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

	public static final int MAX_SIZE = 5 * 1024 * 1024;       // 파일 1개 최대 5MB

	/** use_kind 코드로 폴더를 찾는다 */
	public static String of(String useKind) {
		if ("PRODUCT".equals(useKind)) return PRODUCT;
		if ("ITEM".equals(useKind))    return ITEM;
		if ("RETURN".equals(useKind))  return RETURN;
		if ("PROFILE".equals(useKind)) return PROFILE;
		if ("CERT".equals(useKind))    return CERT;
		return BOARD;
	}

	/** 저장 파일명 — 중복을 피해 앞에 시간값을 붙인다 */
	public static String savedName(String originName) {
		return System.currentTimeMillis() + "_" + originName;
	}
}
