package careshare.common;

/**
 * member — 회원
 * 이용자·돌보미·기관·관리자를 모두 담는 공통 회원 테이블. 돌보미와 기관은 상세 테이블로 이어진다.
 * DB 설계서 v1.0 의 컬럼 정의를 그대로 옮긴 것이다. 컬럼이 바뀌면 여기도 같이 고친다.
 */
public class MemberBean {

	private String memberId;		// 회원 아이디
	private String passwd;		// 비밀번호. SHA-256 해시 고정 64자
	private String memberType;		// 회원 유형 — USER / CAREGIVER / AGENCY / ADMIN
	private String name;		// 이름
	private String phone;		// 연락처
	private String email;		// 이메일
	private String zipcode;		// 우편번호
	private String addr1;		// 기본 주소
	private String addr2;		// 상세 주소. 매칭 확정 후에만 공개
	private String gu;		// 활동 지역. 주소에서 추출한 부산 16개 구·군 중 하나
	private String careGradeYn;		// 장기요양등급 보유 여부 Y/N. 동의 시에만 저장 (SCH-04)
	private String rentGrade;		// 대여 신뢰 등급 (TRS-01)
	private String matchGrade;		// 매칭 신뢰 등급 (TRS-02)
	private String status;		// 이용 상태 — ACTIVE / SUSPENDED / WITHDRAWN
	private String profileImg;		// 프로필 사진 파일명. webapp/img/profile 아래에 둔다
	private String regDate;		// 가입일시

	public String getMemberId() { return memberId; }
	public void setMemberId(String memberId) { this.memberId = memberId; }
	public String getPasswd() { return passwd; }
	public void setPasswd(String passwd) { this.passwd = passwd; }
	public String getMemberType() { return memberType; }
	public void setMemberType(String memberType) { this.memberType = memberType; }
	public String getName() { return name; }
	public void setName(String name) { this.name = name; }
	public String getPhone() { return phone; }
	public void setPhone(String phone) { this.phone = phone; }
	public String getEmail() { return email; }
	public void setEmail(String email) { this.email = email; }
	public String getZipcode() { return zipcode; }
	public void setZipcode(String zipcode) { this.zipcode = zipcode; }
	public String getAddr1() { return addr1; }
	public void setAddr1(String addr1) { this.addr1 = addr1; }
	public String getAddr2() { return addr2; }
	public void setAddr2(String addr2) { this.addr2 = addr2; }
	public String getGu() { return gu; }
	public void setGu(String gu) { this.gu = gu; }
	public String getCareGradeYn() { return careGradeYn; }
	public void setCareGradeYn(String careGradeYn) { this.careGradeYn = careGradeYn; }
	public String getRentGrade() { return rentGrade; }
	public void setRentGrade(String rentGrade) { this.rentGrade = rentGrade; }
	public String getMatchGrade() { return matchGrade; }
	public void setMatchGrade(String matchGrade) { this.matchGrade = matchGrade; }
	public String getStatus() { return status; }
	public void setStatus(String status) { this.status = status; }
	public String getProfileImg() {
		return profileImg;
	}
	public void setProfileImg(String profileImg) {
		this.profileImg = profileImg;
	}
	public String getRegDate() { return regDate; }
	public void setRegDate(String regDate) { this.regDate = regDate; }
}
