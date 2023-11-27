module CategoryCodesHelper

  def custom_drop_down(str)
    custom, clss, mthd = str.to_s.split(':') #CustomDropDown:ServiceOption:all_service_option_list
    klass  = TranstechHelper.get_class(clss) if clss.present?
    return [] unless klass.present? && mthd.present? && klass.respond_to?(mthd)
    klass.send(mthd, {current_user: current_user}).presence || []
  end
end
