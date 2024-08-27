class Integration::Analytics::AnalyticsController < Integration::IntegrationsController
  before_filter :authenticate_api_user
  before_filter :only => [:sweep] {|c| c.api_authorize_filter(:execute_analytics_apis) }

#  before_filter :get_company_and_entity_type


#  def list_and_mark
#    size = params[:size]
#    size = AnalyticsJob::LIMIT  if size > AnalyticsJob::LIMIT  
#    AnalytcsJob.where(entity_type: @entity_type, shipx_cust_id: @company.id).limit(size).update_all(status: AnalyticsJob::MARK)
#    ids = AnalyticsJob.where(entity_type: @enttity_type, shipx_cust_id:@company.id, status: AnalyticsJob::MARK).map{|a| a.entity_id}.uniq.compact
#  end
#
#  def open
#    ids = [params[:id]].flatten
#    AnalyticsJob.where(entity_type: @entity_type, shipx_cust_id: @company.id, entity_id: ids).update_all(status: AnalyticsJob::OPEN)
#  end
#

  def sweep
    batch_ids = [params[:batch_id]].flatten
    records = AnalyticsJob.where(batch_id: batch_ids, status: AnalyticsJob::MARK)
    if records.size == 0 
      render json: {"status": "failed", "message": "Batch Id not found or all records marked as processed"}.as_json
    elsif AnalyticsJob.sweep_batch(batch_ids)
      render json: {"status":"success"}.as_json
    else 
      render json: {"status":"failed"}.as_json
    end
  end


#  def get_company_and_entity_type
#    @company = current_user.company
#    @entity_type = params[:entity_type]
#  end

end
