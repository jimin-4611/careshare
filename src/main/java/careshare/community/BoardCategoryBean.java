package careshare.community;

/**
 * board_category — 게시글 분류 (마스터 데이터)
 *
 * 분류 이름을 화면에 박아 두지 않으려고 만든 표다.
 * 이름을 고치거나 분류를 늘리고 줄일 때 표 한 줄만 바꾸면 모든 화면이 따라 바뀐다.
 * 강사님 지시 : 변경될 수 있는 텍스트는 DB 로 뺀다.
 */
public class BoardCategoryBean {

	private String category;		// 분류 코드 — QNA / STORY / INFO / REVIEW
	private String catName;		// 화면에 보일 이름
	private String catDesc;		// 커뮤니티 홈 카드에 적을 설명
	private String useYn;		// 사용 여부 Y/N. N 이면 화면에서 감춘다
	private int sortNo;		// 화면에 보일 순서

	public String getCategory() {
		return category;
	}
	public void setCategory(String category) {
		this.category = category;
	}
	public String getCatName() {
		return catName;
	}
	public void setCatName(String catName) {
		this.catName = catName;
	}
	public String getCatDesc() {
		return catDesc;
	}
	public void setCatDesc(String catDesc) {
		this.catDesc = catDesc;
	}
	public String getUseYn() {
		return useYn;
	}
	public void setUseYn(String useYn) {
		this.useYn = useYn;
	}
	public int getSortNo() {
		return sortNo;
	}
	public void setSortNo(int sortNo) {
		this.sortNo = sortNo;
	}
}
