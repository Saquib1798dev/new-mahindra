class Uiapi::ProvisionManageController < Uiapi::UiapisController

	def retrigger_provisions
  	provisions = ProvisionDetail.where(id: params[:ids])
		if SidekiqWorker.is_worker_active?(ProvisionDetail) 
			Rails.logger.info("after the statement-ProvisionDetail-xxxx")
			params[:ids].each do |id|
				ProvisionRetriggerWorker.perform_async(id)
			end		
		else
			Rails.logger.info("delayed job for file retrigger  delayed job and not sidekiq")
			provisions.each{ |pd| pd.send_later(:retrigger!) }
		end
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
