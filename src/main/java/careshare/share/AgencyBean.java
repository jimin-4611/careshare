package careshare.share;

/**
 * agency — 기관
 * 용품을 보유하고 대여하는 기관. 공공 데이터로 먼저 등록해 두고 가입하면 회원을 연결한다.
 * DB 설계서 v1.0 의 컬럼 정의를 그대로 옮긴 것이다. 컬럼이 바뀌면 여기도 같이 고친다.
 */
public class AgencyBean {

	private int agencyNo;		// 기관 번호
	private String memberId;		// 연결된 기관 회원. 가입 전에는 비어 있다
	private String agencyName;		// 기관명
	private String agencyType;		// PUBLIC(공공기관) / BRANCH(공단 지정 사업소) / RENTAL(일반 렌탈 업체)
	private String agencyCode;		// 공단 기관 코드. 가입 검증에 쓴다 (AGN-02)
	private String bizNo;		// 사업자등록번호
	private String zipcode;		// 우편번호
	private String addr1;		// 기본 주소
	private String addr2;		// 상세 주소
	private String gu;		// 소재지 구
	private String phone;		// 연락처
	private String openTime;		// 운영 시간
	private String intro;		// 기관 소개
	private String approveStatus;		// PENDING / APPROVED / REJECTED
	private String rejectReason;		// 반려 사유
	private String regDate;		// 등록 일시

	public int getAgencyNo() { return agencyNo; }
	public void setAgencyNo(int agencyNo) { this.agencyNo = agencyNo; }
	public String getMemberId() { return memberId; }
	public void setMemberId(String memberId) { this.memberId = memberId; }
	public String getAgencyName() { return agencyName; }
	public void setAgencyName(String agencyName) { this.agencyName = agencyName; }
	public String getAgencyType() { return agencyType; }
	public void setAgencyType(String agencyType) { this.agencyType = agencyType; }
	public String getAgencyCode() { return agencyCode; }
	public void setAgencyCode(String agencyCode) { this.agencyCode = agencyCode; }
	public String getBizNo() { return bizNo; }
	public void setBizNo(String bizNo) { this.bizNo = bizNo; }
	public String getZipcode() { return zipcode; }
	public void setZipcode(String zipcode) { this.zipcode = zipcode; }
	public String getAddr1() { return addr1; }
	public void setAddr1(String addr1) { this.addr1 = addr1; }
	public String getAddr2() { return addr2; }
	public void setAddr2(String addr2) { this.addr2 = addr2; }
	public String getGu() { return gu; }
	public void setGu(String gu) { this.gu = gu; }
	public String getPhone() { return phone; }
	public void setPhone(String phone) { this.phone = phone; }
	public String getOpenTime() { return openTime; }
	public void setOpenTime(String openTime) { this.openTime = openTime; }
	public String getIntro() { return intro; }
	public void setIntro(String intro) { this.intro = intro; }
	public String getApproveStatus() { return approveStatus; }
	public void setApproveStatus(String approveStatus) { this.approveStatus = approveStatus; }
	public String getRejectReason() { return rejectReason; }
	public void setRejectReason(String rejectReason) { this.rejectReason = rejectReason; }
	public String getRegDate() { return regDate; }
	public void setRegDate(String regDate) { this.regDate = regDate; }
}
