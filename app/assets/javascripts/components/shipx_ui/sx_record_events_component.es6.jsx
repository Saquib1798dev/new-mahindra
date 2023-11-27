class SXRecordEventForm extends React.Component{
	constructor(props)
	{
		super(props);
		this.state = {
      		showModalDialog: true,
      		showErrors: false,
          requests:{ facilities_request: {url: this.props.controller_name && this.props.method_name ? ("/uiapi/".concat(this.props.controller_name).concat("/").concat(this.props.id.toString()).concat("/").concat(this.props.method_name) ) :("/uiapi/facilities/".concat(this.props.facility_id.toString())) },
                     },
     		errors:{
       				event_type:''
      				},
      			event:{
      				event_type: '',
      				occurred_at:getToday(),
      				event_location_facility_id:'',
              reported_by:'',
              description:''
      			},
            eventTypeList:[{label: 'Select event', value:''},{label: 'General', value: '9'}],
            eventFacilitiesList:[]
      
    		}
	}
	handleDismiss()
  	{
   		event.preventDefault();
    	this.setState({showModalDialog:false});
    	this.props.handleDismiss(event);
  	}

  	handleSubmit()
  	{
  		event.preventDefault();
  		if(validateForm(this.state.errors)) {
     			this.setState({showErrors:false});
    			//supplementary service order execution
    			this.recordEvent();
   
    }
     else{
       this.setState({showErrors: true});
      }
  	}

    recordEvent()
    {
      let id = this.props.id;
      let controller_name = this.props.controller_name;
      let record_event_request = {url:"/uiapi/".concat(controller_name).concat("/").concat(id).concat("/record_events"), method: "POST", body: null, id: "generate_event_request"}
      request = record_event_request;
      request.body = {event:this.state.event}; 
      fetchData = new FetchData(request);
      this.setState({isFetching:true})
      fetchData.execute()
        .then(response => {
         return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
         })
        .then(response => {
      
         if(response.ok) {
                    
          this.props.successfulRecordingOfEvent(response.body);
          
         } else {
          // handle error here
         let apiErrorMsg = convert_exception_array_to_string(Object.values(response.body.exception));
                    
          this.props.unsuccessfulRecordingOfEvent(apiErrorMsg);
          
         }
       })
       .catch(error => {
        
        console.log(error);
               
       });
       this.setState({showModalDialog:false, isFetching:false});
    }

    listMount(resp, hadError)
    {
      if(!hadError)
      {
        let eventsFacilitiesList=[];
        eventsFacilitiesList.push({label: 'Select facility', value:''})
        eventsFacilitiesList.push({label:resp.facilities_request.response.facility.name, value: resp.facilities_request.response.facility.id })
        this.setState(prevState=> ({
          eventFacilitiesList: eventsFacilitiesList,
          event:{
            ...prevState.event,
            event_location_facility_id: resp.facilities_request.response.facility.id
          }}));
      }
  }

  handleChangeOfInput(e)
  {
    e.preventDefault();
    let name = e.target.name;
    let value = e.target.value;
    this.setState(prevState=>({
     
      event:{
        ...prevState.event,
        [name] : value
      },
      showErrors:false
    }));
  }


	render()
	{
    var Row = ReactBootstrap.Row;
    var Col = ReactBootstrap.Col;
		return (
      <div>
      <AuthProvider>
       
          <React.Fragment>
          {this.state.showErrors ? (<ErrorContainer errors={this.state.errors}/>) : null}
   
            <FetchAndRender requests={this.state.requests} onMount={(resp,hadError) => this.listMount(resp, hadError)} >
              {({responses, requestHadError}) => (
                  <React.Fragment>
                    {requestHadError ? (                      
                      <div> 
                        {
                          Object.keys(responses).map(k => (
                          responses[k].error? (<div key={k}>{JSON.stringify(responses[k].error.exception.message)}</div>) : null
                          ))
                        } 
                      </div> 
                      ) : (      
                        <div>
                        <SXModal showAlert={this.state.showModalDialog}
                          title={this.props.title}
                          onOkClick={(e)=>this.handleSubmit()}
                          showOKButton={true}
                          handleDismiss={()=>this.handleDismiss()} >
                          <SXFormHorizontal horizontalValue="true" hideSubmitButton={true} >
                          <Row>
                              <Col >
                              <SXSelectGroup className="custom_select" disabled={true} id="event_type" defaultVal={this.state.eventTypeList[1].value} label = "Event Type: " name="event_type" type="select" items={this.state.eventTypeList} onChange ={(e)=> this.handleChangeOfInput(e)} />
                             </Col> 
                             </Row>
                            <Row>
                              <Col >
                              <SXSelectGroup  className="custom_select" disabled={true} errors={this.state.errors.event_facility} mandatory={true} id="event_facility" defaultVal={this.state.eventFacilitiesList[1].value} label = "Event Facility: " name="event_location_facility_id" type="select" items={this.state.eventFacilitiesList} onChange ={(e)=> this.handleChangeOfInput(e)} />
                             </Col> 
                             </Row>
                             <Row>
                              <Col >
                                <SXDatePicker mandatory={true} 
                                showTime={true} 
                                id="event_occurred_at" name="occurred_at" 
                                defaultVal={new Date()} 
                                label={<b>Date of Occurence: </b>} 
                                onChange = {(date) => this.handleChangeOfInput(date)} />
                              </Col>
                             </Row>
                             <Row>
                              <Col >
                                <SXFieldGroup id="reported_by" label="Reported By: " name="reported_by" 
                                  type="text"  
                                  onChange = {(e) => this.handleChangeOfInput(e)} />

                              </Col>
                             </Row>
                             <Row>
                              <Col >
                                <SXMultiLineEdit id="eventNotes" label="Notes: "
                                 name={"description"}
                                 type="textarea" 
                                 onChange = {(e) => this.handleChangeOfInput(e)} />

                              </Col>
                             </Row>
                         </SXFormHorizontal>

                        </SXModal>
                     
                    </div>
                    )}
                  </React.Fragment>

              )}
          </FetchAndRender>
           
          </React.Fragment>
    
      </AuthProvider>
      
      
   
      </div>
      );
	}
}


SXRecordEventForm.defaultProps={
	title: "Record an Event"
}