class Integration::AppsController < Integration::IntegrationsController
  def check_latest_version
    current_app_version = params[:ver]
    app_name = params[:app]
    app_info = Rails.application.config.app_info.send(app_name) if app_name.present?
    raise APIError.new(message: "Invalid Request" , status: APIError::RecordInvalid, code:"API00201") unless current_app_version.present? && app_name.present? && app_info.present?
    upgrade = case 
              when current_app_version < app_info[:minimum_version]
                "ForceUpgrade"
              when current_app_version >= app_info[:current_version] 
                "NA"
              else 
                "UpgradeAvailable"
              end
    response = {upgrade: upgrade, url: app_info[:download_url], available_version: app_info[:current_version], app: app_name}
    respond_to do |format|  
      format.xml { render xml: response.to_xml( root: :app) }
      format.json { render json: response }
    end
  end
end

