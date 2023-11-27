class SupplementaryServiceOrderCancelForm extends React.Component
{
 constructor(props){
    super(props);
    
    this.state = {
      showModalDialog: true,
      showErrors: false,
      errors:{
        cancelation_reason:'Please select reason for cancelation'
      },
      reasonsList: this.getReasonsList(),
      event:{
                  occurred_at: getToday(),
                  description:'',
                  cancelation_reason:''
             }
      
    }
    
  }

  handleDismiss()
  {
    event.preventDefault();
    this.setState({showModalDialog:false});
    this.props.handleDismiss(event);
  }

  getReasonsList(){
  	var reasonsList=[];
    if (this.props.reasons_list && this.props.reasons_list.length > 0)
  	{
      reasonsList.push({value:'', label: 'Select Reason'});
      this.props.reasons_list.map((reason, index) => 
        reasonsList.push({
          value: reason, 
          label: reason,
          
        })        
      );
  }
    return reasonsList;
  }

  onChangeOfInput(e)
  {
    let name= e.target.name;
    let value = e.target.value;
    let errors= this.state.errors;
    
     switch (name) {
        case 'cancelation_reason': 
           errors.cancelation_reason = 
                value === '' 
                ? 'Please select a reason for cancelation'
                : '';
         break;

        default: break;
      }

      
      this.setState(prevState=>({
        ...prevState,
        event:{
        	...prevState.event,
        	[name]: value
        }
        
      }));
    
   
     this.setState(prevState=>({errors }));

    
  }

  handleSubmit(event)
  {
    
    event.preventDefault();
    if(validateForm(this.state.errors)) {
     this.setState({showErrors:false});
    //supplementary service order execution
    this.cancelTaskAPI(event);
   
    }
     else{
       this.setState({showErrors: true});
      }
  }

  cancelTaskAPI(event)
  {
   
   let id = this.props.id;
   let cancel_supplementary_service_order_request = {url:"/uiapi/supplementary_service_orders/".concat(id).concat("/cancel"), method: "POST", body: null, id: "cancel_supplementary_service_order_request"}
    request = cancel_supplementary_service_order_request;
    request.body = {event:this.state.event}; 
    fetchData = new FetchData(request);
    this.setState({isFetching:true})
    fetchData.execute()
      .then(response => {
        return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
       })
       .then(response => {
         if(response.ok) {
          this.props.successfulCancelationOfService(response.body.supplementary_service_order.status, response.body.supplementary_service_order.events);
          
         } else {
          // handle error here
          this.setState(prevState=>({
                ...prevState,
                event:{
                  ...prevState.event,
                  occurred_at: getToday()
                }
              }));
          let apiErrorMsg = convert_exception_array_to_string(Object.values(response.body.exception));
          this.props.unsuccessfulCancelationOfService(apiErrorMsg);
          
          
         }
       })
       .catch(error => {
          
        	console.log(error);
         
       });
       this.setState({showModalDialog:false, isFetching:false});
       
  }

  render()
  {
    var Row = ReactBootstrap.Row;
    var Col = ReactBootstrap.Col;
    let errorCount = 0;
    Object.keys(this.state.errors).map((error,index)  => ( 
         (this.state.errors[error]!='')?errorCount++ : null ));
    return (
      <div>
     
      <SXModal showAlert={this.state.showModalDialog} title={this.props.modalTitle} handleDismiss={(e)=> this.handleDismiss(e)} showOKButton={true} onOkClick={(e)=> this.handleSubmit(e)}>
   		 {this.state.showErrors && errorCount > 0 ? (<ErrorContainer errors={this.state.errors}/>) : null}
      <SXFormHorizontal  hideSubmitButton={true} horizontalValue = "true" >
    	<Row>
      		<Col>
    			<SXDatePicker  showTime={true} id={"date_of_occurence"} label = {<b>Date of Occurence: </b>}name={"occurred_at"} defaultVal={new Date()} onChange = {(e) => this.onChangeOfInput(e)} />
    		</Col>
    	</Row>
      { this.state.reasonsList.length> 0 ?(
        <Row>
         <Col>
            <SXSelectGroup  className="custom_select" errors={this.state.errors.cancelation_reason} mandatory={true} id="cancelationReason" label = "Reason For Cancelation: " name="cancelation_reason" type="select" items={this.state.reasonsList} onChange ={(e)=> this.onChangeOfInput(e)} />
          </Col>
        </Row>): null
      }
    	<Row>
    		<Col>
    			<SXMultiLineEdit id="cancelationNotes" label="Additional Information: " name={"description"} type="textarea"  onChange = {(e) => this.onChangeOfInput(e)} />
    		</Col>
    		</Row>
    </SXFormHorizontal>
    </SXModal>
    </div>
    );
  }

}


SupplementaryServiceOrderCancelForm.defaultProps={
  modalTitle: 'Cancel Service'
}
