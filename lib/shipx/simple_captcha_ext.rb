module SimpleCaptcha
  module ViewHelper

  private
    def generate_simple_captcha_data(code)
      value = ''
      arr = case code
      when 'numeric' then
        (0..9).to_a
      else 
        ("A".."Z").to_a + (0..9).to_a
      end

      return arr.sample(SimpleCaptcha.length).join
    end
  end
end

