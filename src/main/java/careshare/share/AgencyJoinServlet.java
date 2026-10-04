package careshare.share;

import java.io.IOException;
import java.util.Vector;

import careshare.common.MemberBean;
import careshare.common.MemberMgr;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

@WebServlet("/share/agencyJoin")
public class AgencyJoinServlet extends HttpServlet {
	private static final long serialVersionUID = 1L;
	
	protected void doGet(HttpServletRequest request, HttpServletResponse response)
		throws ServletException, IOException{
		HttpSession session = request.getSession(false);
		String memberId = null;
		MemberMgr memberMgr = new MemberMgr();
		MemberBean member = null;
		AgencyMgr agencyMgr = new AgencyMgr();
		Vector<AgencyBean> publicList = null;
		Vector<AgencyBean> branchList = null;

		if(session == null || session.getAttribute("idKey") == null) {
			response.sendRedirect(request.getContextPath() + "/member/login.jsp");
			return;
		}

		memberId = (String)session.getAttribute("idKey");
		member = memberMgr.getMember(memberId);

		if(member == null || !"AGENCY".equals(member.getMemberType())
				|| !"ACTIVE".equals(member.getStatus())) {
			response.sendError(HttpServletResponse.SC_FORBIDDEN,
					"기관 회원만 기관 가입을 신청할 수 있습니다.");
			return;
		}

		try {
			AgencyBean agency = agencyMgr.getAgencyByMemberId(memberId);
			if(agency != null && "REJECTED".equals(agency.getApproveStatus())) {
				request.setAttribute("agency", agency);
			} else if(agency != null) {
				response.sendError(HttpServletResponse.SC_CONFLICT,
						"이미 기관 가입 신청 이력이 있습니다.");
				return;
			}

			/* PUBLIC/BRANCH만 사전 등록 기관에서 선택하며 member_id가 없는 기관만 조회한다. */
			publicList = agencyMgr.getPublicAgencyList();
			branchList = agencyMgr.getBranchAgencyList();
			request.setAttribute("publicList", publicList);
			request.setAttribute("branchList", branchList);
			request.getRequestDispatcher("/member/agencyJoin.jsp")
					.forward(request, response);
		} catch (RuntimeException e) {
			throw new ServletException("기관 가입 신청 화면을 준비하지 못했습니다.", e);
		}
	}
}
