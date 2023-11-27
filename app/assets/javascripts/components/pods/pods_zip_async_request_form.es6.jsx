class PodsZipAsyncRequestForm extends React.Component{
	constructor(props)
	{
		super(props);
		
		this.state = {
			requests: {form_request : { url: "/uiapi/async_requests/get_shippers_or_service_providers" }},
			shipper_list: [],
			service_provider_list: [],
			date_type_list: [],
			consignor_state_list: [],
			consignee_state_list: [],
			date_range_type_list: [],
			disable_date_range: true,
			date_range_type: "",
			date_type: '',
			consignor_state: '',
			consignee_state: '',
			shipper_id: null,
			service_provider_id: null,
			start_date: new Date(),
			end_date: new Date(),
			showErrors: false,
			showToast: false,
      toastMessage: '',
      emails: this.props.current_user_email,
			errors:
			{
				shipper_or_sp_err: this.props.user_type == "service_provider" ? 'Shipper cannot be blank' : 'Service Provider cannot be blank',
				start_and_end_date_diff: '',
				email_format:''
			},

			fetch_pod_zip_request: {url: "/uiapi/async_requests/pods_zip_request", method:"POST", body:null, id:"pods_zip_request"},
		}
		this.focus = this.focus.bind(this);
	}

	focus(){
    window.scrollTo(0, 0);
  }
  onBackButtonPressed(e)
  {
    if(this.props.previous_page)
    {
      window.location = this.props.previous_page; //go back to where you came from
    }
    else
    {
      window.location = "consignments/deliveries" ; //go back to list view
      //window.history.back();
    }
  }

	formMount(resp, hadError)
	{
		if (!hadError)
		{
			let companies_list = [];
			let date_range_type_list = [];
			let date_type_list = [];
			let consignor_state_list = [];
			let consignee_state_list = [];
			let initialLabel = this.props.user_type == "service_provider" ? "Select Shipper" : "Select Service Provider";
			if(resp.form_request.response.companies !=null && resp.form_request.response.companies.length > 1)
			{
				companies_list.push({value:'', label: initialLabel});
			}
			if(resp.form_request.response.consignor_states !=null && resp.form_request.response.consignor_states.length > 1)
			{
				consignor_state_list.push({value:'', label: "Select State"});
			}
			if(resp.form_request.response.consignee_states !=null && resp.form_request.response.consignee_states.length > 1)
			{
				consignee_state_list.push({value:'', label: "Select State"});
			}
			

      resp.form_request.response.companies.map((company, index) => 
        companies_list.push({value: company.company.id, label: company.company.name}));
      
      resp.form_request.response.date_types.map((date_type, index) => 
      	date_type_list.push({value: date_type, label: titleize(date_type)}));

      resp.form_request.response.consignor_states.map((consignor_state, index) => 
      	consignor_state_list.push({value: consignor_state, label: titleize(consignor_state)}));

      resp.form_request.response.consignee_states.map((consignee_state, index) => 
      	consignee_state_list.push({value: consignee_state, label: titleize(consignee_state)}));

      resp.form_request.response.date_range_types.map((date_range_type, index) => 
      	date_range_type_list.push({value: date_range_type, label: titleize(date_range_type)}));
      
      this.setState({shipper_list: this.props.user_type== "service_provider"? companies_list :[] });
      this.setState({service_provider_list: this.props.user_type == "shipper" ? companies_list : []});
      this.setState({date_type_list: date_type_list});
      this.setState({consignor_state_list: consignor_state_list});
      this.setState({consignee_state_list: consignee_state_list});
      this.setState({date_range_type_list: date_range_type_list});
      this.setState({date_range_type: date_range_type_list[4].value});
      this.setState({date_type: date_type_list[1].value});
      this.setState({consignor_state: consignor_state_list.length ? consignor_state_list[0].value : null});
      this.setState({consignee_state: consignee_state_list.length ? consignee_state_list[0].value : null});
      //defaulting the shipper or sp to the first value if there is only one value for shipper or sp
      this.setState({shipper_id: this.props.user_type == "service_provider" && companies_list.length == 1 ? companies_list[0].value : null }); 
			this.setState({service_provider_id: this.props.user_type == "shipper" && companies_list.length ==  1 ? companies_list[0].value : null});
			this.setState(prevState=>({...prevState, showErrors: false, errors: {...prevState.errors, shipper_or_sp_err: companies_list.length == 1 ? '': this.props.user_type =="service_provider" ? 'Please select Shipper' : 'Please select Service Provider'}}));
		}
	}

	handleShipperChange(e)
	{
		e.preventDefault();
		let value = e.target.value;
		let name = e.target.name;
		let errors = this.state.errors;
		errors.shipper_or_sp_err = value === '' ? 'Please select Shipper' :'';
		this.setState(prevState => (
									{
										errors, 
                    [name]: value,
                    showErrors: false
    }));
	}
	handleServiceProviderChange(e)
	{
		e.preventDefault();
		let value = e.target.value;
		let name = e.target.name;
		let errors = this.state.errors;
		errors.shipper_or_sp_err = value === '' ? 'Please select Service Provider' :'';
		this.setState(prevState => (
									{
										errors, 
                    [name]: value,
                    showErrors: false
    }));
	}
	handleDateTypeChange(e)
	{
		e.preventDefault();
		let value = e.target.value;
		let name = e.target.name;
		let errors = this.state.errors;
		this.setState(prevState => (
										{
											...prevState, 
                    [name]: value
    }));
	}
	handleConsignorStateChange(e)
	{
		e.preventDefault();
		let value = e.target.value;
		let name = e.target.name;
		let errors = this.state.errors;
		this.setState(prevState => (
										{
											...prevState, 
                    [name]: value
    }));
	}
	handleConsigneeStateChange(e)
	{
		e.preventDefault();
		let value = e.target.value;
		let name = e.target.name;
		let errors = this.state.errors;
		this.setState(prevState => (
										{
											...prevState, 
                    [name]: value
    }));
	}
	handleDateRangeChange(e)
	{
		let name = e.target.name;
		let value = e.target.value;
		this.setState({[name]: value, disable_date_range: value == "date_range" ? false : true}, () => {
     					this.validateDateRange()
    				});
	}
	onChangeOfStartDate(e)
	{
		let name = e.target.name;
		let value = e.target.value;
		this.setState({[name] : value}, () => {
     					this.validateDateRange()
    				});		
	}
	onChangeOfEndDate(e)
	{
		let name = e.target.name;
		let value = e.target.value;
		this.setState({[name] : value}, () => {
     					this.validateDateRange()
    				});
	}
	validateEmail(name,value)
	{
		let regEx = /^(([^<>()\[\]\\.,;:\s@"]+(\.[^<>()\[\]\\.,;:\s@"]+)*)|(".+"))@((\[[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}])|(([a-zA-Z\-0-9]+\.)+[a-zA-Z]{2,}))$/;
		var result = value.replace(/\s/g, "").split(/,|;/); 
		for (var i = 0; i < result.length; i++) {
  		if (regEx.test(result[i])) {
    			this.setState(prevState=>({...prevState, [name]: value, errors: {...prevState.errors, email_format: ''}}));
  		} else {
    		this.setState(prevState=>({...prevState, errors: {...prevState.errors, email_format: 'Please check email format, e.g. abc@gmail.com'}}));
  		}
	
		}
	}
	onEmailListChange(e)
	{
		let name = e.target.name;
		let value = e.target.value;
		    
		this.validateEmail(name, value);
	
	}

	showToastMessage(messageValue){
    this.setState({showToast:true, toastMessage:messageValue});
  }

  onCloseToast(e){
    this.setState({showToast:false, toastMessage:''});
  }

  onShowPodZipAsyncRequestStatus(e)
  {
  	e.preventDefault();
  	ReactDOM.render(<PodZipAsyncRequests previous_page={window.location.href}/>, document.getElementById('root') );

  }

	treatAsUTC(date) {
    var result = new Date(date);
    result.setMinutes(result.getMinutes() - result.getTimezoneOffset());
    return result;
	}

  daysBetween(startDate, endDate) {
    var millisecondsPerDay = 24 * 60 * 60 * 1000;
    return Math.round((this.treatAsUTC(endDate) - this.treatAsUTC(startDate)) / millisecondsPerDay);
	}

	validateDateRange()
	{
		if(this.state.date_range_type === "date_range"){
			var daysDiff = this.daysBetween(this.state.start_date, this.state.end_date);
			if (daysDiff < 32 && daysDiff >= 0)
			{
				this.setState(prevState =>({...prevState, errors:{...prevState.errors,start_and_end_date_diff: '' }}));
			}
			else{
				if(daysDiff > 32 )
				{
					this.setState(prevState=>({...prevState, errors: {...prevState.errors, start_and_end_date_diff: 'Start date and End date should not have a difference of more than 31 days.' }}));
				}
				if (daysDiff < 0)
				{
					this.setState(prevState=>({...prevState, errors: {...prevState.errors, start_and_end_date_diff: 'Start date has to be before End date.' }}));
				}
			}
		}
		else{
				 this.setState(prevState =>({...prevState, errors:{...prevState.errors,start_and_end_date_diff: '' }}));
		}
		
	}
	constructBodyForFetchingPODZip()
  {
    return({lr: {
    						  service_provider_id: this.state.service_provider_id ,
                  shipper_id: this.state.shipper_id,
                  date_type: this.state.date_type,
                  consignor_state: this.state.consignor_state,
                  consignee_state: this.state.consignee_state,
                  date_range_type: this.state.date_range_type,
                  start_date: this.state.start_date,
                  end_date: this.state.end_date 
                },
                emails: this.state.emails
            }
          );
  }
	fetchPODZip()
	{
		request = this.state.fetch_pod_zip_request;
    let data = this.state.serviceOrder;
    
    request.body = this.constructBodyForFetchingPODZip();
    fetchData = new FetchData(request);
    let apiError = false;
    this.setState({isFetching:true})
    fetchData.execute()
      .then(response => {
        return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
       })
       .then(response => {
         if(response.ok) {
          // We need to have a success alert here 
          // and change state
         
         this.setState({showErrors: false, isFetching: false});
         apiError = false;
         this.showToastMessage(response.body.response.message);
         
         //taking it to the show screen
         //ReactDOM.render(<SupplementaryServiceOrderShow onBackButtonPressed={(e)=>this.onBackButtonPressed(e)} id={response.body.supplementary_service_order.id}/>, document.getElementById('root') );
        
         } else {
          // handle error here
          apiError = true;
          this.setState({isFetching:false, showErrors:false});
         
          let apiErrorMsg = convert_exception_array_to_string(Object.values(response.body.exception));
          this.showToastMessage(apiErrorMsg);
      
   
         }
       })
       .catch(error => {
         console.log(error);
       });
       this.focus();
      
	}

	handleSubmit(e)
	{
		 event.preventDefault();
    if(validateForm(this.state.errors)) {
    
       this.setState({showErrors:false});
      //send the request here
      this.fetchPODZip();

    }
    else{
      this.setState({showErrors: true});
      this.focus();
    }	
	}

	render(){
		const {errors} = this.state;
		const {showErrors} = this.state;
    let errorCount = 0;
    if(showErrors == true)
    {
    	Object.keys(errors).map((error,index)  => ( 
         (errors[error]!='')?errorCount++ : null ));
    }
		return (
			<AuthProvider>
        <IfAuthorized privileges={["can_generate_pods_zip"]} displayForNotAuthorized={DisplayForNotAuthorizedFullWidth}>
					<div>
						{this.state.showToast == true ?(<SXToast message={this.state.toastMessage} show={this.state.showToast} onCloseToast={(e)=>this.onCloseToast(e)}/>):null}
						<PageTitleWithBackButton title={'Request POD Zip'} showBackButton={true} onBackButtonPressed={(e)=>this.onBackButtonPressed(e)}/>
						<SXButton id={'async_request_status_button'} submitName={'Status'} title={"View request status"} onClick={(e)=> this.onShowPodZipAsyncRequestStatus(e)} />
						{
							showErrors  && errorCount > 0 ?<ErrorContainer errors={errors}/> : null
            }
						<FetchAndRender requests = {this.state.requests}  onMount= {(resp,hadError) => this.formMount(resp, hadError)}>
	        		{({responses, requestHadError}) => (
	          		<React.Fragment>
	            		{ requestHadError ? ( 
	              		<div> 
	              		{
                  		Object.keys(responses).map(k => (
                  		responses[k].error? (<div key={k}>{JSON.stringify(responses[k].error)}</div>) : null
                 			))
                  	}
                  	</div>
	            		) : 
	            		(
	            			<div>
											<SXFormHorizontal horizontalValue="true" submitName= {"Email Pod Zip"} onSubmit={(e) => this.handleSubmit(e)} >
			          				<PODZipSPForm items ={this.props.user_type == "service_provider" ? this.state.shipper_list : this.state.service_provider_list} 
			          											date_type_list = {this.state.date_type_list}
			          											consignor_state_list = {this.state.consignor_state_list}
			          											consignee_state_list = {this.state.consignee_state_list}
			          											disable_date_range ={this.state.disable_date_range}
			          											type_label = {this.props.user_type == "service_provider" ? 'Shipper: ' : 'Service Provider: '}
			          											type_name = {this.props.user_type == "service_provider" ? 'shipper_id' : 'service_provider_id'}
			          											date_range_type_list = {this.state.date_range_type_list}
			          											onSelectCriteriaChange = { this.props.user_type == "service_provider" ? ((e) => this.handleShipperChange(e)) : ((e) => this.handleServiceProviderChange(e))} 
			          											onDateTypeChange= {(e)=> this.handleDateTypeChange(e)}
			          											onConsignorStateChange= {(e)=> this.handleConsignorStateChange(e)}
			          											onConsigneeStateChange= {(e)=> this.handleConsigneeStateChange(e)}
			          											onDateRangeChange = {(e) => this.handleDateRangeChange(e)} 
			        												onChangeOfStartDate = {(e) => this.onChangeOfStartDate(e)} 
			        												onChangeOfEndDate = {(e) => this.onChangeOfEndDate(e)} 
			        												emails = {this.state.emails}
			        												email_format = {this.state.errors.email_format}
			        												onEmailListChange = {(e) => this.onEmailListChange(e)} />
			        				</SXFormHorizontal>
										</div> 
										)
	            		}
	          		</React.Fragment>)
	        		}
      			</FetchAndRender> 
      		</div>
				</IfAuthorized>
			</AuthProvider>

			);
	}
}

const PODZipSPForm = (props) => {

  var Row = ReactBootstrap.Row;
  var Col = ReactBootstrap.Col;

  return (
    <div >
     <Row>
    	<Col sm="4">
     		<SXSelectGroup chosen={true} id="shipper_or_sp" label ={props.type_label} defaultVal = {props.items[0].value} 
     									 disabled = {props.items.length == 1 ? true :false} 
     									 name={props.type_name} type="select" items={props.items} 
     									 mandatory={true} onChange={(e) => props.onSelectCriteriaChange(e)} />
     	</Col>
     </Row>

     <Row>
     	<Col sm="4">
     		<SXSelectGroup chosen={true} id="dateType" label ="Date Type: " defaultVal = {props.date_type_list[1].value} name="date_type" type="select" items={props.date_type_list} onChange={(e) => props.onDateTypeChange(e)} />
     	</Col>
     </Row>
     <Row>
      <Col sm={4}>
        <SXSelectGroup chosen={true}  id="dateRangeType" defaultVal={props.date_range_type_list[4].value} label = "Date: " name="date_range_type" type="select" items={props.date_range_type_list} onChange ={(e)=> props.onDateRangeChange(e)} />
      </Col>  
      <Col sm={6}>
      <Row >
      	<Col sm="4">
        	<SXDatePicker showTime={false} mandatory={false}  
        					disabled ={props.disable_date_range}
                  id="start_date" name="start_date" 
                  defaultVal={new Date()} 
                  label={''}
                  onChange = {(e) => props.onChangeOfStartDate(e)} />
        </Col>
        <Col sm={1}>
        	to
        </Col>
        
      	<Col sm="4">
        	<SXDatePicker showTime={false} mandatory={false}  
        					disabled={props.disable_date_range}
                  id="end_date" name="end_date" 
                  defaultVal={new Date()}
                  onChange = {(e) => props.onChangeOfEndDate(e)} />
        </Col>
      </Row>
     </Col> 
     </Row>
     <Row>
     	<Col sm="4">
     		<SXSelectGroup chosen={true} id="consignorState" label ="Consignor State: "  name="consignor_state" type="select" items={props.consignor_state_list} onChange={(e) => props.onConsignorStateChange(e)}/>
     	</Col>
     	<Col sm="4">
     		<SXSelectGroup chosen={true} id="consigneeState" label ="Consignee State: " name="consignee_state" type="select" items={props.consignee_state_list} onChange={(e) => props.onConsigneeStateChange(e)}/>
     	</Col>
     </Row>
     <Row>
     	<Col sm={4}>
        <SXFieldGroup id="emails"
                disabled={false} 
                defaultValue={props.emails} 
                errors={props.email_format}
                title = {'Comma seperated email ids'}
                hint= {'comma seperated email ids'}
                label="Email: " name="emails" type="text"  onChange = {(e) => props.onEmailListChange(e)} />
      </Col>

     </Row>
    </div>
  );
}