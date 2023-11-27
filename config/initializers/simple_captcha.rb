SimpleCaptcha.setup do |captcha_config|
  captcha_config.tmp_path = Rails.root + 'tmp'
  captcha_config.length = 6
  captcha_config.distortion = 'medium'
end
