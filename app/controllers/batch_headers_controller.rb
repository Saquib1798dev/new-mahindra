class BatchHeadersController < DesktopController
    before_filter :get_provision_header
    
    def index
        @type = params[:type]
        @period_type = params[:period_type]
        @batch_headers = [] 
        case @type
        when "RevenueBatchHeader"
            @batch_headers = @provision_header.revenue_batches
        when "CostBatchHeader"
            @batch_headers = @provision_header.cost_batches
        end
        @batch_headers
    end

    def show
        @type = params[:type]
        @period_type = params[:period_type]
        @batch = BatchHeader.find_by_id(params[:id].to_i)
        @provision_details = []
        case @type
        when "RevenueBatchHeader"
            @provision_details = @batch.revenue_provision_details
        when "CostBatchHeader"
            @provision_details = @batch.cost_provision_details
        end
    end

    def get_provision_header
        @provision_header = ProvisionHeader.find_by_id(params[:provision_header_id])
    end
end
