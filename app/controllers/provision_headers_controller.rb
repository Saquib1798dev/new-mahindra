class ProvisionHeadersController < DesktopController
    before_filter :get_provision_period

    def index
        @type = params[:type]
        @period_type = params[:period_type]
        @provision_headers = [] 
        case @type
        when "ReviseProvisionHeader"
            @provision_headers = @provision_period.revise_provisions_headers
        when "NewProvisionHeader"
            @provision_headers = @provision_period.new_provisions_headers
        end
        @provision_headers
    end

    def post_header
        provision_header = ProvisionHeader.find_by_id(params[:id])
        if provision_header.offline_post_data
            flash[:notice] = "Provision Header Post Successfully"
        else
            flash[:error] =  provision_header.errors.present? ? provision_header.errors.messages[:base][0] : "Unable to Close Provision Period"
        end
        redirect_to provision_period_provision_headers_path(:type => params[:type], :period_type => params[:period_type])
    end

    def get_provision_period
        @provision_period = ProvisionPeriod.find_by_id(params[:provision_period_id])
    end

end