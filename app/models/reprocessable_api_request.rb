class ReprocessableApiRequest < ActiveRecord::Base
  require "yaml"

  belongs_to :reprocessed_by_user, class_name: 'User'
  belongs_to :company

  REPROCESSED = "reprocessed"
  REPROCESSED_WITH_ERROR = "reprocessed_w_error"
  ERROR = "error"
  STATES_FOR_REPROCESSING = [ ERROR, REPROCESSED_WITH_ERROR]

  def self.save_for_reprocess(request, original_params, response, current_user_id, current_company_id, controller_class_name, action_name)
    params = ActiveSupport::HashWithIndifferentAccess.new(JSON.parse(original_params))
    return if params[:reprocess].present?
    env_keys_to_copy = [ "HTTP_X_SHIPX_API_KEY", "action_dispatch.request.path_parameters",
                        "action_dispatch.request.request_parameters", "REQUEST_METHOD",  "HTTP_ACCEPT", "CONTENT_TYPE"]
    _env={}
    env_keys_to_copy.each{|k| _env[k] = request.env[k]}
    _env["action_dispatch.request.parameters"] = params
    _env_yaml = _env.to_yaml
    _req = ReprocessableApiRequest.new
    _req.original_request = _req.last_request = _env_yaml
    _req.last_params = original_params
    _req.controller_class = controller_class_name
    _req.action_name = action_name
    _req.original_response = _req.last_response = response.body
    _req.last_response_code = response.status
    _req.state = "error"
    _req.user_id = current_user_id
    _req.company_id = current_company_id
    _req.save!
  end

  def reprocess!(modified_params_str, processed_by_user_id)
    begin
      _params = ActiveSupport::HashWithIndifferentAccess.new(JSON.parse( modified_params_str.presence || self.last_params))
    rescue Exception => e
      raise "Unable to parse params -" + e.to_s
    end
    _params[:reprocess] = true
    _env = YAML.load(original_request)
    _env["action_dispatch.request.parameters"] =  _params
    klass = Object.const_get controller_class
    controller = klass.new
    controller.request = ActionDispatch::Request.new(_env)
    _res = ActionDispatch::Response.new
    controller.response = _res
    controller.process(action_name.to_sym)
    self.last_response_code = _res.status
    self.last_response = _res.body
    self.last_params = modified_params_str
    self.last_request = _env.to_yaml
    self.state = _res.status >=200 && _res.status <=299 ? REPROCESSED : REPROCESSED_WITH_ERROR
    self.reprocessed_by_user_id = processed_by_user_id
    self.save!

  end

  def reprocessed_by_user_name
    reprocessed_by_user&.name
  end

end

# == Schema Information
#
# Table name: reprocessable_api_requests
#
#  id                     :integer          not null, primary key
#  controller_class       :string(50)
#  action_name            :string(50)
#  original_request       :text(16777215)
#  last_request           :text(16777215)
#  last_params            :text(16777215)
#  original_response      :text(16777215)
#  last_response          :text(16777215)
#  last_response_code     :string(20)
#  state                  :string(20)
#  user_id                :integer
#  company_id             :integer
#  reprocessed_by_user_id :integer
#  creator_id             :integer
#  updater_id             :integer
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#
