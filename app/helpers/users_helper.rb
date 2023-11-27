# == Schema Information
#
# Table name: users
#
#  id                          :integer          not null, primary key
#  login                       :string(255)
#  email                       :string(255)
#  crypted_password            :string(40)
#  salt                        :string(40)
#  created_at                  :datetime
#  updated_at                  :datetime
#  remember_token              :string(255)
#  remember_token_expires_at   :datetime
#  name                        :string(40)
#  mobile_number               :string(20)
#  facility_id                 :integer
#  fax_number                  :string(20)
#  creator_id                  :integer
#  updater_id                  :integer
#  is_management               :boolean
#  designation                 :string(25)
#  filter                      :string(255)
#  notify_by_email             :boolean          default(FALSE)
#  notify_by_sms               :boolean          default(FALSE)
#  company_id                  :integer
#  api_key                     :string(60)
#  privilege_group_id          :integer
#  logged_in_at                :datetime
#  current_user_token          :string(255)
#  last_login_attempt          :datetime
#  unsuccessful_login_attempts :integer          default(0)
#  last_sign_in_at             :datetime
#  accepted_term_at            :datetime
#  is_disabled                 :boolean          default(FALSE)
#  disabled_at                 :datetime
#
# Indexes
#
#  index_users_on_api_key      (api_key)
#  index_users_on_company_id   (company_id)
#  index_users_on_email        (email)
#  index_users_on_facility_id  (facility_id)
#  index_users_on_login        (login)
#

module UsersHelper
  def setup_user_for_registration(user)
    user.tap { |user|
      user.build_facility if user.facility.blank?
      user.facility.build_company if user.facility.company.blank?
    }
  end

  def link_new_user_link(form, bottom=false)
    position = bottom ? 'before' : 'append'
    element = bottom ? "$('.linked_user').last()" : 'linked_users_table'
    form.fields_for :linked_users, form.object.linked_users.build, :child_index => 'NEW_RECORD' do |linked_user|
      link_to_function '+ add_user', "$('##{element}').#{position}('#{escape_javascript(render(partial: '/users/added_linked_user', locals: { linked_user: linked_user.object}))}');", id: 'add_user', :data => { :foo => render(partial: '/users/added_linked_user', locals: { linked_user: linked_user.object})}
    end
  end

  

#  def country_code_parse(user)
#      country_code = number_to_phone(user.mobile_number, :area_code => true).gsub(/^0|^\+ /,'')
#      country_code = country_code.split(' ',2)
#      return country_code
#  end
end
