package careshare.common;

/**
 * site_text — 화면 안내 문구   담당 : 케어 ① (팀장)
 *
 * 화면의 제목·설명·단계 안내 같은 문구를 JSP 에 박아 두지 않고 이 표에 둔다.
 * 강사님 지시 : 바뀔 수 있는 글자는 DB 로 빼고, 관리자가 화면에서 직접 고친다.
 * JSP 에는 문구 이름(text_key)만 적는다. 화면에 찍는 일은 PageText 가 한다.
 */
public class SiteTextBean {

	private String textKey;		// 문구 이름. 예 care.home.need.title
	private String pageKey;		// 문구가 나오는 화면. 예 care/home
	private String label;		// 관리자가 고칠 때 보이는 설명
	private String content;		// 화면에 나오는 문구. 여러 줄은 줄바꿈으로 나눈다
	private String multiYn;		// 여러 줄 문구인지 Y/N
	private int sortNo;		// 같은 화면 안에서의 순서
	private String updId;		// 마지막으로 고친 관리자 아이디
	private String updDate;		// 마지막으로 고친 일시

	public String getTextKey() { return textKey; }
	public void setTextKey(String textKey) { this.textKey = textKey; }
	public String getPageKey() { return pageKey; }
	public void setPageKey(String pageKey) { this.pageKey = pageKey; }
	public String getLabel() { return label; }
	public void setLabel(String label) { this.label = label; }
	public String getContent() { return content; }
	public void setContent(String content) { this.content = content; }
	public String getMultiYn() { return multiYn; }
	public void setMultiYn(String multiYn) { this.multiYn = multiYn; }
	public int getSortNo() { return sortNo; }
	public void setSortNo(int sortNo) { this.sortNo = sortNo; }
	public String getUpdId() { return updId; }
	public void setUpdId(String updId) { this.updId = updId; }
	public String getUpdDate() { return updDate; }
	public void setUpdDate(String updDate) { this.updDate = updDate; }
}
