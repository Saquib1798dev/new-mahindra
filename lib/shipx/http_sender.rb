require 'net/http'
require 'net/https'
require 'open-uri'
require 'cgi'

class HttpSender
  attr_reader :url, :skip_ssl_verify, :read_timeout, :open_timeout

  def initialize(sUrl, skip_ssl_verify=false, opts={})
    @url = parse(sUrl)
    opts = opts.presence || {}
    Rails.logger.info("recieved from attrs => opts: #{opts}")
    Rails.logger.info("recieved otps attrs => open_timeout: #{opts[:open_timeout]}, read_timeout: #{opts[:read_timeout]}")
    @read_timeout = opts[:read_timeout] || 10
    @open_timeout = opts[:open_timeout] || 10
    @skip_ssl_verify = skip_ssl_verify.present?

    Rails.logger.info("Using open_timeout: #{@open_timeout}, read_timeout: #{@read_timeout}")
    Rails.logger.warn("Unable to parse #{sUrl}") unless url.present?
  end


  def get(headers={})
    return unless url.present?

    res = http_session.start do |http|
      req = Net::HTTP::Get.new(url.request_uri.presence || "/")
      req.basic_auth(URI.decode(url.user), URI.decode(url.password)) if url.password.present?
      headers.each do |header, value|
        req[header] = value
      end
      http.request(req)
    end

    res
  end

  def post_xml(xml_data, headers={})
    return unless url.present? && xml_data.present?

    res = http_session.start do |http|
      req = Net::HTTP::Post.new(url.request_uri.presence || "/")
      req.content_type = 'application/xml'
      req.basic_auth(URI.decode(url.user), URI.decode(url.password)) if url.password.present?
      headers.each do |header, value|
        req[header] = value
      end
      req.body = xml_data
      http.request(req)
    end

    res
  end

  def send_json(verb, json_data, headers={}, basic_auth={})
    return unless url.present? && json_data.present?

    res = http_session.start do |http|
      # net_http_action = verb == :post ? Net::HTTP::Post : Net::HTTP::Put
      if(verb == :post)
        net_http_action = Net::HTTP::Post 
      elsif (verb == :patch)
        net_http_action = Net::HTTP::Patch
      else
        net_http_action = Net::HTTP::Put
      end

      req = net_http_action.new(url.request_uri.presence || "/")
      req.content_type = 'application/json'
      req.basic_auth(URI.decode(basic_auth[:user].presence || url.user), URI.decode(basic_auth[:password].presence || url.password)) if url.password.present? || basic_auth.present?
      headers.each do |header, value|
        req[header] = value
      end
      req.body = json_data
      http.request(req)
    end

    res
  end

  def post_json(json_data, headers={}, basic_auth={})
    send_json(:post, json_data, headers, basic_auth)
  end

  def patch_json(json_data, headers={}, basic_auth={})
    send_json(:patch, json_data, headers, basic_auth)
  end


  def post_form(form_data, headers={})
    return unless url.present? && form_data.present?

    res = http_session.start do |http|
      req = Net::HTTP::Post.new(url.request_uri.presence || "/")
      req.content_type = 'application/json'
      req.basic_auth(URI.decode(url.user), URI.decode(url.password)) if url.password.present?
      headers.each do |header, value|
        req[header] = value
      end
      req.set_form_data(form_data.presence|| {})
      http.request(req)
    end

    res
  end

  def post_blank(headers={}, basic_auth={})
    return unless url.present?

    res = http_session.start do |http|
      req = Net::HTTP::Post.new(url.request_uri.presence || "/")
      req.basic_auth(URI.decode(basic_auth[:user].presence || url.user), URI.decode(basic_auth[:password].presence || url.password)) if url.password.present? || basic_auth.present?
      headers.each do |header, value|
        req[header] = value
      end
      http.request(req)
    end
    res
  end

  def post_urlencoded(form_data,headers={})
    return unless url.present? && form_data.present?

    res = http_session.start do |http|
      req = Net::HTTP::Post.new(url.request_uri.presence || "/")
      req.content_type = 'application/x-www-form-urlencoded'
      headers.each do |header, value|
        req[header] = value
      end
      req.body = form_data
      http.request(req)
    end
    res
  end

  def put_json(json_data, headers={}, basic_auth={})
    send_json(:put, json_data, headers, basic_auth)
  end


  def post_text(text_data, headers={})
    return unless url.present? && text_data.present?

    res = http_session.start do |http|
      req = Net::HTTP::Post.new(url.request_uri.presence || "/")
      req.content_type = 'text/plain'
      req.basic_auth(URI.decode(url.user), URI.decode(url.password)) if url.password.present?
      headers.each do |header, value|
        req[header] = value
      end
      req.body = text_data
      http.request(req)
    end

    res
  end

  private

  def parse(sUrl)
    return unless sUrl.present?
    parsed = URI.parse(sUrl)
    return parsed if parsed.present? && parsed.host.present? && parsed.scheme.present? 
  end

  def http_session
    Net::HTTP.new(url.host, url.port).tap do |session|
      session.read_timeout = read_timeout.to_i if read_timeout.to_i > 0
      session.open_timeout = open_timeout.to_i if open_timeout.to_i > 0
      session.use_ssl = true if url.scheme == "https"
      session.verify_mode = OpenSSL::SSL::VERIFY_NONE if skip_ssl_verify
    end
  end
end

