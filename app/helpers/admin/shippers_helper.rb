module Admin::ShippersHelper
  def no_login_present_before_activate_message(shipper)
    if shipper.try(:primary_user).try(:login).blank?
      "User does not have a login. Please assign login before this account can be activated."
    end
  end
end
