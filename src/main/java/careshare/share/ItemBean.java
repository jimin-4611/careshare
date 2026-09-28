package careshare.share;

/**
 * item — 실물
 * 제품에 속한 개별 물품 1대. 대여 가능 수량은 이 테이블의 상태로 센다.
 * DB 설계서 v1.0 의 컬럼 정의를 그대로 옮긴 것이다. 컬럼이 바뀌면 여기도 같이 고친다.
 */
public class ItemBean {

	private int itemNo;		// 실물 번호
	private int productNo;		// 제품 번호
	private String mgmtNo;		// 관리번호. 등록 시 자동 부여
	private String grade;		// 상태 등급 — H(상) / M(중) / L(하)
	private String status;		// AVAILABLE / RESERVED / RENTED / CHECKING / REPAIR / DISCARDED
	private String lastCleanDate;		// 최근 소독일
	private String regDate;		// 등록 일시

	public int getItemNo() { return itemNo; }
	public void setItemNo(int itemNo) { this.itemNo = itemNo; }
	public int getProductNo() { return productNo; }
	public void setProductNo(int productNo) { this.productNo = productNo; }
	public String getMgmtNo() { return mgmtNo; }
	public void setMgmtNo(String mgmtNo) { this.mgmtNo = mgmtNo; }
	public String getGrade() { return grade; }
	public void setGrade(String grade) { this.grade = grade; }
	public String getStatus() { return status; }
	public void setStatus(String status) { this.status = status; }
	public String getLastCleanDate() { return lastCleanDate; }
	public void setLastCleanDate(String lastCleanDate) { this.lastCleanDate = lastCleanDate; }
	public String getRegDate() { return regDate; }
	public void setRegDate(String regDate) { this.regDate = regDate; }
}
