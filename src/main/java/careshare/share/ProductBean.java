package careshare.share;

/**
 * product — 제품
 * 모델 단위의 물품 정보. 실제 대여되는 것은 여기에 속한 실물이다.
 * DB 설계서 v1.0 의 컬럼 정의를 그대로 옮긴 것이다. 컬럼이 바뀌면 여기도 같이 고친다.
 */
public class ProductBean {

	private int productNo;		// 제품 번호
	private int agencyNo;		// 보유 기관
	private String category;	// 품목 분류
	private String targetType; // SENIOR(어르신 복지용구) / DISABLED(장애인 보조기기) / INFANT(영유아 용품)
	private String itemName;		// 품목명. 물품 태그와 이름을 맞춘다
	private String maker;		// 제조사
	private String modelName;		// 모델명
	private String spec;		// 규격
	private int rentFee;		// 월 대여료(원). 0 이면 무료
	private int maxDays;		// 최대 대여 기간(일)
	private String benefitYn;		// 장기요양 급여 적용 여부 Y/N. 어르신 복지용구에만 쓴다
	private double avgSatisfaction;		// 평균 만족도. 이용 후기 등록 시 갱신 (STA-01)
	private int rentalCount;		// 누적 대여 횟수
	private String regDate;		// 등록 일시

	/* ── 아래는 product 테이블의 컬럼이 아니다.
	      통합 검색(totalSearch.jsp)과 메인(화면 1)에서 기관 이름과 대여 가능 수를 함께
	      보여 주려고 담아 두는 자리다. TotalSearchMgr 로 읽을 때만 값이 들어간다. ── */
	private String agencyName;		// 기관 이름
	private String agencyGu;		// 기관이 있는 구
	private int availableCount;		// 지금 대여 가능한 실물 수
	private int agencyCount;		// 이 품목을 가진 기관 수 (인기 용품에서 품목별로 묶을 때)

	public int getProductNo() { return productNo; }
	public void setProductNo(int productNo) { this.productNo = productNo; }
	public int getAgencyNo() { return agencyNo; }
	public void setAgencyNo(int agencyNo) { this.agencyNo = agencyNo; }
	public String getCategory() { return category; }
	public void setCategory(String category) { this.category = category; }
	public String getItemName() { return itemName; }
	public void setItemName(String itemName) { this.itemName = itemName; }
	public String getMaker() { return maker; }
	public void setMaker(String maker) { this.maker = maker; }
	public String getModelName() { return modelName; }
	public void setModelName(String modelName) { this.modelName = modelName; }
	public String getSpec() { return spec; }
	public void setSpec(String spec) { this.spec = spec; }
	public int getRentFee() { return rentFee; }
	public void setRentFee(int rentFee) { this.rentFee = rentFee; }
	public int getMaxDays() { return maxDays; }
	public void setMaxDays(int maxDays) { this.maxDays = maxDays; }
	public String getBenefitYn() { return benefitYn; }
	public void setBenefitYn(String benefitYn) { this.benefitYn = benefitYn; }
	public double getAvgSatisfaction() { return avgSatisfaction; }
	public void setAvgSatisfaction(double avgSatisfaction) { this.avgSatisfaction = avgSatisfaction; }
	public int getRentalCount() { return rentalCount; }
	public void setRentalCount(int rentalCount) { this.rentalCount = rentalCount; }
	public String getRegDate() { return regDate; }
	public void setRegDate(String regDate) { this.regDate = regDate; }
	public String getAgencyName() { return agencyName; }
	public void setAgencyName(String agencyName) { this.agencyName = agencyName; }
	public String getAgencyGu() { return agencyGu; }
	public void setAgencyGu(String agencyGu) { this.agencyGu = agencyGu; }
	public int getAvailableCount() { return availableCount; }
	public void setAvailableCount(int availableCount) { this.availableCount = availableCount; }
	public int getAgencyCount() { return agencyCount; }
	public void setAgencyCount(int agencyCount) { this.agencyCount = agencyCount; }
	public String getTargetType() {return targetType;}
	public void setTargetType(String targetType) {this.targetType = targetType;}
}
