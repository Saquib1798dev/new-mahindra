class MllPasswordValidator
  include PasswordValidator

  EXTRA_CHAR = [ '$', '%', '!', '@', '*', '#', '&']
  ALPHABETS = ('a'..'z').to_a
  DIGITS = ('0'..'9').to_a

  def self.password_expiration_interval
    90
  end

  def ui_password_change_notifaction_time
    15.days
  end

  def self.password_history_count
    return 3
  end

  def self.generate_password
    rest = Rails.application.config.shipx_password_min_length - 8
    rest = 0 if rest < 0
    Array.new.tap do |pass|
      pass.concat(EXTRA_CHAR.sort_by{ rand }[0..1])
      pass.concat(DIGITS.sort_by{ rand }[0..1])
      pass.concat(ALPHABETS.sort_by{ rand }[0..2])
      pass.concat(ALPHABETS.map(&:upcase).sort_by{ rand }[0..rest])
    end.sort_by { rand }.join
  end

  def valid?
    return true if password.blank?
    long_enough? && has_uppercase_letters? && 
        has_digits? && has_extra_chars? && 
        has_downcase_letters? 
  end

  def self.constraints
    Array.new.tap do |arr|
      arr.push "Password length should be 8 or more"
      arr.push "Password should have at least one upper case letter"
      arr.push "Password should have at least one lower case letter"
      arr.push "Password should have at least one digit"
      arr.push "Password should have at least one of " + EXTRA_CHAR.join(", ")
      arr.push "Password should not be same as last 3 password"
    end
  end

  private
  def long_enough?
    password.strip.length >= Rails.application.config.shipx_password_min_length
  end

  def has_uppercase_letters?
    password.match(/[A-Z]/).present?
  end

  def has_digits?
    password.match(/\d/).present?
  end

  def has_extra_chars?
    password.match(Regexp.new("[" + EXTRA_CHAR.join + "]")).present?
  end

  def has_downcase_letters?
    password.match(/[a-z]/).present?
  end
end

