class CompanyAnalyticsConfig < ActiveRecord::Base

  belongs_to        :company
  after_save        :clear_company_privilege_symbols_cache
  SYSTEM_VIEWS = ["consignment_dashboard", "challan_dashboard", "invoice_dashboard", "invoice_detail_dashboard"]
  METABASE_ID = "metabase_id"
  CUSTOM_VIEW = "custom"
  VIEW_TYPE = "type"
  VIEW_GROUP = "view_group"
  VIEW_PARAMS = "view_params"
  VIEW_HEIGHT = "view_height"
  VIEWS = "views"
  VIEW_TYPE_DASHBOARD = "dashboard"
  VIEW_TYPE_QUESTION =  "question"

  def self.view_params(_view_params)
    view_params_arr = _view_params.is_a?(String) && _view_params.include?(',') ? _view_params.split(',') : [_view_params].flatten.compact
    view_params_arr.reject!{|v| !v.present?}
    [view_params_arr].push(*["company_id", "facility_id"]).flatten.compact.uniq
  end

  def add_or_update_view(name, metabase_id, view_group, view_params, type = VIEW_TYPE_DASHBOARD, custom = false, height = nil )
    if view(name).present?
      errors.add(:base, "View already exists")
      # Update not supported yet. Don't want somebody to accidentally overwrite an existing view :)
      return false
    end
    self.config_json = '{"views": {} }' unless self.config_json.present?
    config_hash = JSON.parse(self.config_json)
    _metabase_id = Integer(metabase_id) rescue metabase_id
    _view_params = CompanyAnalyticsConfig.view_params(view_params)
    new_view = {METABASE_ID => _metabase_id, VIEW_TYPE => type, CUSTOM_VIEW => custom, VIEW_PARAMS => _view_params , VIEW_GROUP => view_group, VIEW_HEIGHT => height }
    config_hash[VIEWS][name] = new_view
    self.config_json = config_hash.to_json
    self.save!
  end 

  def view(name)
    self.config_json = '{"views": {} }' unless self.config_json.present?
    config_hash = JSON.parse(self.config_json)
    config_hash[VIEWS][name]
  end

  def destroy_view(name)
    config_hash = JSON.parse(config_json)
    views = config_hash[VIEWS].keys
    if views.include?(name)
      config_hash[VIEWS].delete(name)
      self.config_json = config_hash.to_json
      "View Deleted Successfully" if self.save!
    else
      "Customer Analytics View Not found"
    end
  end

  private

  def clear_company_privilege_symbols_cache
    return unless company.present?
    company.company_privilege_symbols_clear_cache
  end
end

# == Schema Information
#
# Table name: company_analytics_configs
#
#  id                             :integer          not null, primary key
#  analytics_base_url             :string(100)
#  api_key                        :string(100)
#  analytics_company_admin_user   :string(50)
#  analytics_company_admin_passwd :string(50)
#  config_json                    :text
#  company_id                     :integer
#  analytics_enabled              :boolean
#  creator_id                     :integer
#  updater_id                     :integer
#  created_at                     :datetime         not null
#  updated_at                     :datetime         not null
#
# Indexes
#
#  index_company_analytics_configs_on_company_id  (company_id)
#
