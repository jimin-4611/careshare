<%@page import="careshare.common.AlarmBean"%>
<%@page import="careshare.common.AlarmMgr"%>
<%@page contentType="text/html; charset=UTF-8"%>
<%
	if (session.getAttribute("idKey") == null) {
		response.sendRedirect(request.getContextPath() + "/member/login.jsp");
		return;
	}
	
	String idKey = (String) session.getAttribute("idKey");
	String act = request.getParameter("act");
	
	AlarmMgr amgr = new AlarmMgr();
	
	if("readall".equals(act)){
		amgr.readAllAlarm(idKey);
		
		response.sendRedirect(request.getContextPath() + "/alarm/list.jsp");
		return;
	}
	
	if ("read".equals(act)) {
		String alarmNoStr = request.getParameter("alarm_no");

		if (alarmNoStr == null || alarmNoStr.trim().isEmpty()) {
			response.sendRedirect(request.getContextPath() + "/alarm/list.jsp");
			return;
		}

		try {
			int alarmNo = Integer.parseInt(alarmNoStr);
			AlarmBean bean = amgr.getAlarm(alarmNo, idKey);
			
			if(bean == null){
				response.sendRedirect(request.getContextPath() + "/alarm/list.jsp");
				return;
			}
			
			amgr.readAlarm(alarmNo, idKey);
			String linkUrl = bean.getLinkUrl();
			
			if(linkUrl != null && !linkUrl.trim().isEmpty()){
				response.sendRedirect(request.getContextPath() + linkUrl);
				return;
			}
		} catch (NumberFormatException e) {
			response.sendRedirect(request.getContextPath() + "/alarm/list.jsp");
			return;
		}
	}
	
	response.sendRedirect(request.getContextPath() + "/alarm/list.jsp");
	return;
%>