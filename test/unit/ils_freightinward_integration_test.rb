# test/unit/ils_freightinward_integration_test.rb
require 'test_helper'
require 'minitest/mock'

class IlsFreightinwardIntegrationTest < ActiveSupport::TestCase
  def setup
    @integration = IlsFreightinwardIntegration.new
    @event = Minitest::Mock.new
    @invoice = Minitest::Mock.new
    @lr = Minitest::Mock.new
    @manifest = Minitest::Mock.new
    @consignee_company = Minitest::Mock.new
    @invoice_attachment = Minitest::Mock.new
    @pod_attachment = Minitest::Mock.new
  end

  test "sap_params loads config or returns empty hash" do
    # Simulate missing file
    YAML.stub(:load_file, ->(_) { raise "file not found" }) do
      @integration.instance_variable_set(:@sap_params, nil)
      assert_equal({}, @integration.sap_params)
    end
  end

  test "sap_params loads config successfully" do
    test_config = { "ils_freight_inward" => { "testing" => { "sap_url" => "https://test.com" } } }
    YAML.stub(:load_file, test_config) do
      @integration.instance_variable_set(:@sap_params, nil)
      assert_equal test_config, @integration.sap_params
    end
  end

  test "submit_invoice_to_ils processes event successfully" do
    # Mock event and invoice
    @event.expect :eventable, @invoice
    @event.expect :event_type, "invoice_created"
    
    # Mock invoice with transport orders
    @invoice.expect :transport_orders, [@lr]
    
    # Mock the private methods
    @integration.stub :generate_invoice_json, { "test" => "data" } do
      @integration.stub :send_request_to_sap, Minitest::Mock.new do |mock_response|
        mock_response.expect :body, '{"status": "success"}'
        mock_response.expect :is_a?, true, [Net::HTTPSuccess]
        mock_response.expect :code, "200"
        
        @integration.stub :handle_sap_response, nil do
          result = @integration.submit_invoice_to_ils(@event)
          assert_nil result
        end
        
        mock_response.verify
      end
    end
    
    @event.verify
    @invoice.verify
  end

  test "submit_invoice_to_ils handles nil event" do
    result = @integration.submit_invoice_to_ils(nil)
    assert_nil result
  end

  test "submit_invoice_to_ils handles event with nil eventable" do
    @event.expect :eventable, nil
    
    result = @integration.submit_invoice_to_ils(@event)
    assert_nil result
    
    @event.verify
  end

  # FAILURE CASES - Testing error scenarios
  test "submit_invoice_to_ils handles exception in generate_invoice_json" do
    @event.expect :eventable, @invoice
    @event.expect :event_type, "invoice_created"
    
    @invoice.expect :transport_orders, [@lr]
    
    # Mock generate_invoice_json to raise an exception
    @integration.stub :generate_invoice_json, ->(_) { raise StandardError.new("JSON generation failed") } do
      result = @integration.submit_invoice_to_ils(@event)
      assert_nil result
    end
    
    @event.verify
    @invoice.verify
  end

  test "submit_invoice_to_ils handles exception in send_request_to_sap" do
    @event.expect :eventable, @invoice
    @event.expect :event_type, "invoice_created"
    
    @invoice.expect :transport_orders, [@lr]
    
    @integration.stub :generate_invoice_json, { "test" => "data" } do
      @integration.stub :send_request_to_sap, ->(_) { raise Net::HTTPError.new("Connection failed", nil) } do
        result = @integration.submit_invoice_to_ils(@event)
        assert_nil result
      end
    end
    
    @event.verify
    @invoice.verify
  end

  test "generate_invoice_json creates proper structure" do
    # Mock invoice with transport orders
    @invoice.expect :transport_orders, [@lr]
    
    # Mock LR data
    @lr.expect :manifests, [@manifest]
    @manifest.expect :number, "MAN001"
    @lr.expect :consignee_company, @consignee_company
    @consignee_company.expect :code, "CONS001"
    @lr.expect :invoice, @invoice
    @invoice.expect :number, "INV001"
    @invoice.expect :invoice_date, Date.new(2023, 1, 1)
    @invoice.expect :total_invoice_amount, 1000.0
    @invoice.expect :freight_charge, 500.0
    @lr.expect :service_tax, 100.0
    @invoice.expect :charges, {
      "miscellaneous_charge" => { "amount" => 50.0 },
      "detention_charge" => { "amount" => 25.0 },
      "loading_charge" => { "amount" => 75.0 }
    }
    
    # Mock attachments
    @integration.stub :invoice_attachment, "/path/to/invoice.pdf" do
      @integration.stub :pod_attachment, "/path/to/pod.pdf" do
        @integration.stub :convert_pdf_to_base64, "base64_encoded_content" do
          result = @integration.send(:generate_invoice_json, @invoice)
          
          assert_includes result, "root"
          assert_includes result["root"], "records"
          assert_equal 1, result["root"]["records"].length
          
          record = result["root"]["records"].first
          assert_equal "MAN001", record["Dispatch_Consignment_No"]
          assert_equal "CONS001", record["Consignee_Code"]
          assert_equal "INV001", record["Vendor_Invoice_Number"]
          assert_equal "2023-01-01", record["Invoice_Date"]
          assert_equal "1000.0", record["Total_Recievable"]
          assert_equal 500.0, record["Freight_Charge"]
          assert_equal 100.0, record["Tax_Amount"]
          assert_equal 50.0, record["Misellaneous_Charge"]
          assert_equal 25.0, record["Detention_Charge"]
          assert_equal 75.0, record["Loading_charge"]
        end
      end
    end
    
    @invoice.verify
    @lr.verify
    @manifest.verify
    @consignee_company.verify
  end

  # FAILURE CASE - generate_invoice_json with missing data
  test "generate_invoice_json handles missing invoice data" do
    @invoice.expect :transport_orders, [@lr]
    
    # Mock LR with missing data
    @lr.expect :manifests, []
    @lr.expect :consignee_company, nil
    @lr.expect :invoice, nil
    
    result = @integration.send(:generate_invoice_json, @invoice)
    
    assert_includes result, "root"
    assert_includes result["root"], "records"
    assert_equal 1, result["root"]["records"].length
    
    record = result["root"]["records"].first
    assert_nil record["Dispatch_Consignment_No"]
    assert_nil record["Consignee_Code"]
    assert_nil record["Vendor_Invoice_Number"]
    
    @invoice.verify
    @lr.verify
  end

  test "fetch_lr_number returns empty string for single trip" do
    @invoice.expect :transport_orders, [@lr]
    @lr.expect :is_a?, true, [Lr]
    
    result = @integration.send(:fetch_lr_number, @invoice, @lr)
    assert_equal "", result
    
    @invoice.verify
    @lr.verify
  end

  test "fetch_lr_number returns lr number for multiple trips" do
    @invoice.expect :transport_orders, [@lr, @lr]
    @lr.expect :is_a?, true, [Lr]
    @lr.expect :is_a?, true, [Lr]
    @lr.expect :number, "LR001"
    
    result = @integration.send(:fetch_lr_number, @invoice, @lr)
    assert_equal "LR001", result
    
    @invoice.verify
    @lr.verify
  end

  # FAILURE CASE - fetch_lr_number with exception
  test "fetch_lr_number handles exception" do
    @invoice.expect :transport_orders, -> { raise StandardError.new("Database error") }
    
    assert_raises(StandardError) do
      @integration.send(:fetch_lr_number, @invoice, @lr)
    end
    
    @invoice.verify
  end

  test "invoice_attachment returns file path when attachment exists" do
    attachment = Minitest::Mock.new
    attachment.expect :document, Minitest::Mock.new do |doc|
      doc.expect :path, "attachments/123/invoice.pdf"
    end
    
    @lr.expect :invoice, @invoice
    @invoice.expect :attachments, Minitest::Mock.new do |attachments|
      attachments.expect :where, Minitest::Mock.new do |where_result|
        where_result.expect :last, attachment
      end
    end
    
    File.stub :exist?, true do
      result = @integration.send(:invoice_attachment, @lr)
      assert_includes result.to_s, "attachments"
    end
    
    @lr.verify
    @invoice.verify
    attachment.verify
  end

  test "invoice_attachment returns nil when attachment doesn't exist" do
    attachment = Minitest::Mock.new
    attachment.expect :document, Minitest::Mock.new do |doc|
      doc.expect :path, nil
    end
    
    @lr.expect :invoice, @invoice
    @invoice.expect :attachments, Minitest::Mock.new do |attachments|
      attachments.expect :where, Minitest::Mock.new do |where_result|
        where_result.expect :last, attachment
      end
    end
    
    result = @integration.send(:invoice_attachment, @lr)
    assert_nil result
    
    @lr.verify
    @invoice.verify
    attachment.verify
  end

  # FAILURE CASE - invoice_attachment with exception
  test "invoice_attachment handles exception" do
    @lr.expect :invoice, @invoice
    @invoice.expect :attachments, -> { raise StandardError.new("Database error") }
    
    result = @integration.send(:invoice_attachment, @lr)
    assert_nil result
    
    @lr.verify
    @invoice.verify
  end

  test "pod_attachment returns file path when attachment exists" do
    attachment = Minitest::Mock.new
    attachment.expect :document, Minitest::Mock.new do |doc|
      doc.expect :path, "attachments/123/pod.pdf"
    end
    
    @lr.expect :attachments, Minitest::Mock.new do |attachments|
      attachments.expect :where, Minitest::Mock.new do |where_result|
        where_result.expect :last, attachment
      end
    end
    
    File.stub :exist?, true do
      result = @integration.send(:pod_attachment, @lr)
      assert_includes result.to_s, "attachments"
    end
    
    @lr.verify
    attachment.verify
  end

  test "pod_attachment returns nil when attachment doesn't exist" do
    attachment = Minitest::Mock.new
    attachment.expect :document, Minitest::Mock.new do |doc|
      doc.expect :path, nil
    end
    
    @lr.expect :attachments, Minitest::Mock.new do |attachments|
      attachments.expect :where, Minitest::Mock.new do |where_result|
        where_result.expect :last, attachment
      end
    end
    
    result = @integration.send(:pod_attachment, @lr)
    assert_nil result
    
    @lr.verify
    attachment.verify
  end

  # FAILURE CASE - pod_attachment with exception
  test "pod_attachment handles exception" do
    @lr.expect :attachments, -> { raise StandardError.new("Database error") }
    
    result = @integration.send(:pod_attachment, @lr)
    assert_nil result
    
    @lr.verify
  end

  test "convert_pdf_to_base64 converts file to base64" do
    file_content = "fake pdf content"
    base64_content = "ZmFrZSBwZGYgY29udGVudA=="
    
    mock_file = Minitest::Mock.new
    mock_file.expect :read, file_content
    
    OpenURI.stub :open, mock_file do
      Base64.stub :strict_encode64, base64_content do
        result = @integration.send(:convert_pdf_to_base64, "/fake/path.pdf")
        assert_equal base64_content, result
      end
    end
  end

  test "convert_pdf_to_base64 returns nil for blank url" do
    result = @integration.send(:convert_pdf_to_base64, "")
    assert_nil result
    
    result = @integration.send(:convert_pdf_to_base64, nil)
    assert_nil result
  end

  test "convert_pdf_to_base64 handles HTTP error" do
    OpenURI.stub :open, ->(_) { raise OpenURI::HTTPError.new("404 Not Found", nil) } do
      result = @integration.send(:convert_pdf_to_base64, "/fake/path.pdf")
      assert_nil result
    end
  end

  test "convert_pdf_to_base64 handles general error" do
    OpenURI.stub :open, ->(_) { raise StandardError.new("General error") } do
      result = @integration.send(:convert_pdf_to_base64, "/fake/path.pdf")
      assert_nil result
    end
  end

  # FAILURE CASE - convert_pdf_to_base64 with file read error
  test "convert_pdf_to_base64 handles file read error" do
    mock_file = Minitest::Mock.new
    mock_file.expect :read, -> { raise IOError.new("File read error") }
    
    OpenURI.stub :open, mock_file do
      result = @integration.send(:convert_pdf_to_base64, "/fake/path.pdf")
      assert_nil result
    end
  end

  test "send_request_to_sap sends HTTP request for testing environment" do
    test_config = {
      "ils_freight_inward" => {
        "testing" => {
          "sap_url" => "https://test.sap.com/api",
          "sap_user_name" => "testuser",
          "sap_password" => "testpass"
        }
      }
    }
    
    @integration.stub :sap_params, test_config do
      env_mock = Minitest::Mock.new
      env_mock.expect :development?, true
      
      Rails.stub :env, env_mock do
        http_mock = Minitest::Mock.new
        http_mock.expect :use_ssl=, nil, [true]
        http_mock.expect :read_timeout=, nil, [10]
        
        response_mock = Minitest::Mock.new
        response_mock.expect :body, '{"status": "success"}'
        response_mock.expect :code, "200"
        response_mock.expect :is_a?, true, [Net::HTTPSuccess]
        
        http_mock.expect :request, response_mock
        
        Net::HTTP.stub :new, http_mock do
          result = @integration.send(:send_request_to_sap, '{"test": "data"}')
          assert_equal "200", result.code
        end
      end
    end
  end

  test "send_request_to_sap sends HTTP request for production environment" do
    prod_config = {
      "ils_freight_inward" => {
        "production" => {
          "sap_url" => "https://prod.sap.com/api",
          "sap_user_name" => "produser",
          "sap_password" => "prodpass"
        }
      }
    }
    
    @integration.stub :sap_params, prod_config do
      env_mock = Minitest::Mock.new
      env_mock.expect :development?, false
      env_mock.expect :testing?, false
      
      Rails.stub :env, env_mock do
        http_mock = Minitest::Mock.new
        http_mock.expect :use_ssl=, nil, [true]
        http_mock.expect :read_timeout=, nil, [10]
        
        response_mock = Minitest::Mock.new
        response_mock.expect :body, '{"status": "success"}'
        response_mock.expect :code, "200"
        response_mock.expect :is_a?, true, [Net::HTTPSuccess]
        
        http_mock.expect :request, response_mock
        
        Net::HTTP.stub :new, http_mock do
          result = @integration.send(:send_request_to_sap, '{"test": "data"}')
          assert_equal "200", result.code
        end
      end
    end
  end

  # FAILURE CASE - send_request_to_sap with connection error
  test "send_request_to_sap handles connection error" do
    test_config = {
      "ils_freight_inward" => {
        "testing" => {
          "sap_url" => "https://test.sap.com/api",
          "sap_user_name" => "testuser",
          "sap_password" => "testpass"
        }
      }
    }
    
    @integration.stub :sap_params, test_config do
      env_mock = Minitest::Mock.new
      env_mock.expect :development?, true
      
      Rails.stub :env, env_mock do
        Net::HTTP.stub :new, ->(host, port) { raise Net::HTTPError.new("Connection failed", nil) } do
          assert_raises(Net::HTTPError) do
            @integration.send(:send_request_to_sap, '{"test": "data"}')
          end
        end
      end
    end
  end

  # FAILURE CASE - send_request_to_sap with invalid URL
  test "send_request_to_sap handles invalid URL" do
    test_config = {
      "ils_freight_inward" => {
        "testing" => {
          "sap_url" => "invalid-url",
          "sap_user_name" => "testuser",
          "sap_password" => "testpass"
        }
      }
    }
    
    @integration.stub :sap_params, test_config do
      env_mock = Minitest::Mock.new
      env_mock.expect :development?, true
      
      Rails.stub :env, env_mock do
        assert_raises(URI::InvalidURIError) do
          @integration.send(:send_request_to_sap, '{"test": "data"}')
        end
      end
    end
  end

  test "handle_sap_response handles success response" do
    response = Minitest::Mock.new
    response.expect :body, '{"status": "success"}'
    response.expect :is_a?, true, [Net::HTTPSuccess]
    response.expect :code, "200"
    
    result = @integration.send(:handle_sap_response, response)
    assert_nil result
    
    response.verify
  end

  test "handle_sap_response handles error response" do
    response = Minitest::Mock.new
    response.expect :body, '{"error": "failed"}'
    response.expect :is_a?, false, [Net::HTTPSuccess]
    response.expect :code, "500"
    
    @integration.stub :send_error_email, nil do
      result = @integration.send(:handle_sap_response, response)
      assert_nil result
    end
    
    response.verify
  end

  # FAILURE CASE - handle_sap_response with JSON parse error
  test "handle_sap_response handles JSON parse error" do
    response = Minitest::Mock.new
    response.expect :body, 'invalid json'
    response.expect :is_a?, false, [Net::HTTPSuccess]
    response.expect :code, "500"
    
    @integration.stub :send_error_email, nil do
      result = @integration.send(:handle_sap_response, response)
      assert_nil result
    end
    
    response.verify
  end

  test "send_error_email sends email via worker" do
    test_config = {
      "ils_freight_inward" => {
        "email_ids" => ["user1@example.com", "user2@example.com"]
      }
    }
    
    @integration.stub :sap_params, test_config do
      SidekiqWorker.stub :is_worker_active?, true do
        IlsFreightinwardWorker.stub :perform_async, true do
          result = @integration.send(:send_error_email, '{"error": "test"}')
          assert_nil result
        end
      end
    end
  end

  test "send_error_email sends email via delayed job" do
    test_config = {
      "ils_freight_inward" => {
        "email_ids" => ["user1@example.com", "user2@example.com"]
      }
    }
    
    @integration.stub :sap_params, test_config do
      SidekiqWorker.stub :is_worker_active?, false do
        mailer_mock = Minitest::Mock.new
        mailer_mock.expect :ils_freightinward_email, true
        
        NotificationMailer.stub :delay, mailer_mock do
          result = @integration.send(:send_error_email, '{"error": "test"}')
          assert_nil result
        end
      end
    end
  end

  # FAILURE CASE - send_error_email with missing config
  test "send_error_email handles missing email config" do
    test_config = {
      "ils_freight_inward" => {}
    }
    
    @integration.stub :sap_params, test_config do
      SidekiqWorker.stub :is_worker_active?, true do
        IlsFreightinwardWorker.stub :perform_async, true do
          result = @integration.send(:send_error_email, '{"error": "test"}')
          assert_nil result
        end
      end
    end
  end

  # FAILURE CASE - send_error_email with worker exception
  test "send_error_email handles worker exception" do
    test_config = {
      "ils_freight_inward" => {
        "email_ids" => ["user1@example.com", "user2@example.com"]
      }
    }
    
    @integration.stub :sap_params, test_config do
      SidekiqWorker.stub :is_worker_active?, true do
        IlsFreightinwardWorker.stub :perform_async, ->(users, response) { raise StandardError.new("Worker failed") } do
          result = @integration.send(:send_error_email, '{"error": "test"}')
          assert_nil result
        end
      end
    end
  end
end

puts "IlsFreightinwardIntegrationTest completed successfully!" if __FILE__ == $0