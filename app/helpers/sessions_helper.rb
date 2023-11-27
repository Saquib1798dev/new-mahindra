module SessionsHelper
  def tracking_apk_exists?
    file_name = File.join apk_folder, tracking_apk_file_name
    file_name.present? && File.exists?(file_name) 
  end

  def tracking_apk_url
    apk_url + tracking_apk_file_name
  end

  def tracking_apk_file_name
    'ConsignmentTracking.apk'
  end

  def tracking_apk_image
    'm_tracking.png'
  end

  def custom_tracking_apk_image_exists?
    file_name = File.join(default_theme_folder, tracking_apk_image) if default_theme_folder.present?
    file_name.present? && File.exists?(file_name)
  end

  def custom_tracking_apk_image
    "#{default_theme_url}/#{tracking_apk_image}"
  end

  def tracking_apk_image_tag
    image = custom_tracking_apk_image_exists? ? custom_tracking_apk_image : tracking_apk_image
    image_tag(image, :alt => 'Consignment Tracking', :title => 'Download consignment tracking app', :class => 'tipsy_tag')
  end

  def vt_apk_exists?
    file_name = File.join apk_folder, vt_apk_file_name
    file_name.present? && File.exists?(file_name)
  end

  def vt_apk_url
    apk_url + vt_apk_file_name
  end

  def vt_apk_file_name
    'VehicleTrackingApp.apk'
  end

  def vt_apk_image
    'm_tracking.png'
  end

  def custom_vt_apk_image_exists?
    file_name = File.join(default_theme_folder, vt_apk_image) if default_theme_folder.present?
    file_name.present? && File.exists?(file_name)
  end

  def custom_vt_apk_image
    "#{default_theme_url}/#{vt_apk_image}"
  end

  def vt_apk_image_tag
    image = custom_vt_apk_image_exists? ? custom_vt_apk_image : vt_apk_image
    image_tag(image, :alt => 'Vehicle Tracking', :title => 'Download vehicle tracking app', :class => 'tipsy_tag')
  end

  def caa_apk_exists?
    file_name = File.join apk_folder, caa_apk_file_name
    file_name.present? && File.exists?(file_name)
  end

  def caa_apk_url
    apk_url + caa_apk_file_name
  end

  def caa_apk_file_name
    'ConsigneeAppointmentApp.apk'
  end

  def caa_apk_image
    'm_tracking.png'
  end

  def custom_caa_apk_image_exists?
    file_name = File.join(default_theme_folder, caa_apk_image) if default_theme_folder.present?
    file_name.present? && File.exists?(file_name)
  end

  def custom_caa_apk_image
    "#{default_theme_url}/#{caa_apk_image}"
  end

  def caa_apk_image_tag
    image = custom_caa_apk_image_exists? ? custom_caa_apk_image : caa_apk_image
    image_tag(image, :alt => 'Consignee Appointment', :title => 'Download consignee appointment app', :class => 'tipsy_tag')
  end

end
