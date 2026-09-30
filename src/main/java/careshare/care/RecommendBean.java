package careshare.care;

/**
 * recommend — 추천 결과
 * 추천 계산 결과를 저장한다. 양방향이므로 direction 으로 구분한다.
 * DB 설계서 v1.0 의 컬럼 정의를 그대로 옮긴 것이다. 컬럼이 바뀌면 여기도 같이 고친다.
 */
public class RecommendBean {

	private int recNo;		// 일련번호
	private String direction;		// TO_CAREGIVER(요청서→돌보미) / TO_REQUEST(공고→요청서)
	private int requestNo;		// 요청서 번호
	private int postNo;		// 구직 공고 번호
	private String caregiverId;		// 추천된 돌보미
	private int score;		// 추천 점수 0~100
	private String reason;		// 추천 이유 문장
	private String regDate;		// 계산 일시

	/* ── 아래는 recommend 테이블의 컬럼이 아니다.
	      추천 목록 화면(화면 5)에서 돌보미 정보를 함께 보여 주려고
	      member · caregiver 를 같이 읽어 담아 두는 자리다.
	      listRecommend() 로 읽을 때만 값이 들어간다.            ── */
	private String maskName;		// 이름 가운데를 가린 것. 예) 김○○
	private String gender;		// M / F
	private String ageRange;		// 연령대
	private String gu;		// 활동 지역
	private int careerYear;		// 경력 연수
	private double avgRating;		// 평균 평점
	private int reviewCount;		// 후기 수
	private int pay;		// 시간당 희망 금액
	private String payNego;		// 금액 협의 가능 Y/N
	private String matchGrade;		// 매칭 신뢰 등급
	private int responseRate;
	private String profileImg;		// 프로필 사진 파일명. 없으면 화면에서 이니셜을 보여 준다		// 문의 응답률(%)

	public int getRecNo() { return recNo; }
	public void setRecNo(int recNo) { this.recNo = recNo; }
	public String getDirection() { return direction; }
	public void setDirection(String direction) { this.direction = direction; }
	public int getRequestNo() { return requestNo; }
	public void setRequestNo(int requestNo) { this.requestNo = requestNo; }
	public int getPostNo() { return postNo; }
	public void setPostNo(int postNo) { this.postNo = postNo; }
	public String getCaregiverId() { return caregiverId; }
	public void setCaregiverId(String caregiverId) { this.caregiverId = caregiverId; }
	public int getScore() { return score; }
	public void setScore(int score) { this.score = score; }
	public String getReason() { return reason; }
	public void setReason(String reason) { this.reason = reason; }
	public String getRegDate() { return regDate; }
	public void setRegDate(String regDate) { this.regDate = regDate; }

	public String getMaskName() { return maskName; }
	public void setMaskName(String maskName) { this.maskName = maskName; }
	public String getGender() { return gender; }
	public void setGender(String gender) { this.gender = gender; }
	public String getAgeRange() { return ageRange; }
	public void setAgeRange(String ageRange) { this.ageRange = ageRange; }
	public String getGu() { return gu; }
	public void setGu(String gu) { this.gu = gu; }
	public int getCareerYear() { return careerYear; }
	public void setCareerYear(int careerYear) { this.careerYear = careerYear; }
	public double getAvgRating() { return avgRating; }
	public void setAvgRating(double avgRating) { this.avgRating = avgRating; }
	public int getReviewCount() { return reviewCount; }
	public void setReviewCount(int reviewCount) { this.reviewCount = reviewCount; }
	public int getPay() { return pay; }
	public void setPay(int pay) { this.pay = pay; }
	public String getPayNego() { return payNego; }
	public void setPayNego(String payNego) { this.payNego = payNego; }
	public String getMatchGrade() { return matchGrade; }
	public void setMatchGrade(String matchGrade) { this.matchGrade = matchGrade; }
	public int getResponseRate() { return responseRate; }
	public void setResponseRate(int responseRate) { this.responseRate = responseRate; }

	public String getProfileImg() {
		return profileImg;
	}
	public void setProfileImg(String profileImg) {
		this.profileImg = profileImg;
	}
}
