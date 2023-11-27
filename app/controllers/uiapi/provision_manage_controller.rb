class Uiapi::ProvisionManageController < Uiapi::UiapisController

	def retrigger_provisions
  	provisions = ProvisionDetail.where(id: params[:ids])
  	provisions.each{ |pd| pd.send_later(:retrigger!) } 
  	respond_to do |format|
		  format.json{render json: {message: "#{provisions.size} Provisions Retriggered successfully (In a queue)"}, status: :ok}
	  end
	end

	def close_provisions
		provisions = ProvisionDetail.where(id: params[:ids])
  	provisions.each{ |pd| pd.close! } 
		respond_to do |format|
		  format.json{render json: {message: "#{provisions.size} Provisions Closed successfully"}, status: :ok}
	  end
	end	  

end
