package careshare.share;

public class SearchBean {
	private int agencyNo;
	private String agencyName;
	private String agencyType;
	private String address;
	private String benefitYn;
	private int availableCnt;
	private int totalCnt;
	private int minFee;
	
	public SearchBean() {
	}
	
	
	
	public int getAgencyNo() {
		return agencyNo;
	}
	public void setAgencyNo(int agencyNo) {
		this.agencyNo = agencyNo;
	}
	public String getAgencyName() {
		return agencyName;
	}
	public void setAgencyName(String agencyName) {
		this.agencyName = agencyName;
	}
	public String getAgencyType() {
		return agencyType;
	}
	public void setAgencyType(String agencyType) {
		this.agencyType = agencyType;
	}
	public String getAddress() {
		return address;
	}
	public void setAddress(String address) {
		this.address = address;
	}
	public String getBenefitYn() {
		return benefitYn;
	}
	public void setBenefitYn(String benefitYn) {
		this.benefitYn = benefitYn;
	}
	public int getAvailableCnt() {
		return availableCnt;
	}
	public void setAvailableCnt(int availableCnt) {
		this.availableCnt = availableCnt;
	}
	public int getTotalCnt() {
		return totalCnt;
	}
	public void setTotalCnt(int totalCnt) {
		this.totalCnt = totalCnt;
	}
	public int getMinFee() {
		return minFee;
	}
	public void setMinFee(int minFee) {
		this.minFee = minFee;
	}
	
	
	
}
