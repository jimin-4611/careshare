package careshare.common;

/**
 * tag — 태그
 * 물품 태그와 상황 태그. 관리자가 관리하며 삭제하지 않고 use_yn 으로 끈다 (ADM-06).
 * DB 설계서 v1.0 의 컬럼 정의를 그대로 옮긴 것이다. 컬럼이 바뀌면 여기도 같이 고친다.
 */
public class TagBean {

	private String tagCode;		// 태그 코드
	private String tagName;		// 화면에 표시되는 이름
	private String tagKind;		// ITEM(물품) / SITUATION(상황)
	private String targetType;		// 상황 태그의 적용 대상 — SENIOR / DISABLED / INFANT
	private String keywords;		// 자동 제안용 단어 목록. 쉼표로 구분하며 공백을 넣지 않는다 (MAT-02)
	private String useYn;		// 사용 여부 Y/N. N 이면 새로 선택할 수 없으나 기존 기록은 유지된다
	private int sortNo;		// 표시 순서

	/* tag 테이블의 컬럼이 아니다.
	   인기 태그를 뽑을 때 그 태그가 붙은 게시글 수를 담아 두는 자리다.
	   listPopularTag() 로 읽을 때만 값이 들어간다. */
	private int useCount;

	public String getTagCode() { return tagCode; }
	public void setTagCode(String tagCode) { this.tagCode = tagCode; }
	public String getTagName() { return tagName; }
	public void setTagName(String tagName) { this.tagName = tagName; }
	public String getTagKind() { return tagKind; }
	public void setTagKind(String tagKind) { this.tagKind = tagKind; }
	public String getTargetType() { return targetType; }
	public void setTargetType(String targetType) { this.targetType = targetType; }
	public String getKeywords() { return keywords; }
	public void setKeywords(String keywords) { this.keywords = keywords; }
	public String getUseYn() { return useYn; }
	public void setUseYn(String useYn) { this.useYn = useYn; }
	public int getSortNo() { return sortNo; }
	public void setSortNo(int sortNo) { this.sortNo = sortNo; }

	public int getUseCount() { return useCount; }
	public void setUseCount(int useCount) { this.useCount = useCount; }
}
