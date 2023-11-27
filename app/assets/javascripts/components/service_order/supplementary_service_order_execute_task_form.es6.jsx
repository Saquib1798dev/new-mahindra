class ExecuteTaskForm extends React.Component
{
  constructor(props){
    super(props);
    let today = new Date();
    this.state = {
      showModalDialog: true,
      showErrors: false,
      errors: this.getErrorsList(),
      supplementary_service_order_lines_attributes: this.getSupplementaryServiceOrderLinesAttributes(),
      event: { occurred_at: today }
    }
  
  }

  handleDismiss()
  {
    event.preventDefault();
    this.setState({showModalDialog:false});
    this.props.handleDismiss(event);
  }

  getErrorsList()
  {
    let errorsList=[];
    this.props.supplementary_service_order_lines.map((service_order_line, index) =>{
      errorsList.push({id: service_order_line.id, error:''});

    });
    return errorsList;
  }

  getSupplementaryServiceOrderLinesAttributes(){
    let supplementary_service_order_lines_list = [];
      
    this.props.supplementary_service_order_lines.map((service_order_line, index)=>{
      supplementary_service_order_lines_list.push( {id: service_order_line.id,
        service_item_id: service_order_line.service_item_id,
        allow_float: service_order_line.service_item.allow_float_for_unit_type,
        supplementary_service_order_id: service_order_line.supplementary_service_order_id,
        unit_type: service_order_line.unit_type,
        units: service_order_line.units,
        units_completed: service_order_line.units_completed,
        service_item: service_order_line.service_item,
        units_remaining: 0 //this so that the dfault value of units to be completed is equal to remaining units
      });});
    
    return supplementary_service_order_lines_list;
  }

  onChangeOfEventInput(e)
  {
    let name = e.target.name;
    let value = e.target.value;
    this.setState(prevState=>({

      event:{
        ...prevState.event,
        [name] : value
      }
    }));
  }

  onChangeOfInput(e, index)
  {
    let name= e.target.name;
    let errors= this.state.errors;
    var value;
    var units;
    var units_completed;
    var units_remaining;
  
    if(isNumeric(e.target.value))
    {
      let supplementary_service_order_lines = this.state.supplementary_service_order_lines_attributes;
      let allow_float = supplementary_service_order_lines[index].allow_float;
     
      if(allow_float)
      {
        value = parseFloat(e.target.value);
        units = parseFloat(supplementary_service_order_lines[index].units );
        units_completed = parseFloat(supplementary_service_order_lines[index].units_completed)
        units_remaining = isNaN(units-(units_completed+value)) ? 0.0 : (units-units_completed-value);
      }
      else{
        value = parseInt(e.target.value);
        units = parseInt(supplementary_service_order_lines[index].units);
        units_completed = parseInt(supplementary_service_order_lines[index].units_completed);
        units_remaining = isNaN(units-(units_completed+value)) ? 0 : (units-units_completed-value);

      }
      

      switch (name) {
        case 'units_to_be_completed': 
           errors[index].error = 
                units_remaining < 0 || units_remaining > units
                ? 'enter a number between 0 and '.concat((units-units_completed).toString())
                : (allow_float && !isPositiveFloat(e.target.value)? 'please enter a positive decimal value': (!allow_float && !isPositiveInteger(e.target.value)? 'enter a positive whole number' : ''));
         break;

        default: break;
      }

      supplementary_service_order_lines[index].units_remaining = isNaN(units_remaining) ? 0.0: units_remaining;
      this.setState(prevState=>({
        ...prevState,
        supplementary_service_order_lines_attributes: supplementary_service_order_lines
      }));
    }
    else{
        errors[index].error = 'please enter a valid number';
     }
     this.setState(prevState=>({errors,showErrors:false }));

    
  }

  handleSubmit(event)
  {
    
    event.preventDefault();
    if(validateExecuteForm(this.state.errors)) {
     this.setState({showErrors:false});
    //supplementary service order execution
    this.executeTaskAPI(event);
   
    }
     else{
       this.setState({showErrors: true});
      }
  }

  executeTaskAPI(event)
  {
   let id = this.props.service_order_id;
   let execute_supplementary_service_order_request = {url:"/uiapi/supplementary_service_orders/".concat(id).concat("/execute"), method: "POST", body: null, id: "execute_supplementary_service_order_request"}
    request = execute_supplementary_service_order_request;
    request.body = {supplementary_service_order_lines_attributes:this.state.supplementary_service_order_lines_attributes, event:this.state.event};
    fetchData = new FetchData(request);
    this.setState({isFetching:true})
    fetchData.execute()
      .then(response => {
        return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
       })
       .then(response => {
      
         if(response.ok) {
                    
          this.props.successfulExecutionOfService(response.body.supplementary_service_order);
          
         } else {
          // handle error here
           let apiErrorMsg = convert_exception_array_to_string(Object.values(response.body.exception));        
          this.props.unsuccessfulExecutionOfService(apiErrorMsg);
          
         }
       })
       .catch(error => {
        
        console.log(error);
               
       });
       this.setState({showModalDialog:false, isFetching:false});
       
   
  }
  render()
  {
    let errorCount = 0;
    var Row = ReactBootstrap.Row;
    var Col = ReactBootstrap.Col;

    (this.state.errors).map((error,index)  => ( 
         (error.error!='')?errorCount++ : null ));
    return (
      <div>
      
      <SXModal showAlert={this.state.showModalDialog}
               title={this.props.modalTitle}
               onOkClick={(e)=>this.handleSubmit(e)}
               showOKButton={true}
               handleDismiss={()=>this.handleDismiss()} >
      {this.state.showErrors && errorCount>0 ? (<ExecuteFormErrorContainer errors={this.state.errors}/>) : null}
      <SXFormHorizontal horizontalValue="true" hideSubmitButton={true} >
        <Row>
          <Col>
            <SXDatePicker  showTime={true} id={"date_of_occurence"} label = {<b>Date of Occurence: </b>} name="occurred_at"
                 defaultVal={this.state.event.occurred_at} onChange = {(e) => this.onChangeOfEventInput(e)} />
          </Col>
        </Row>
        <SXTable striped responsive >
                <thead>
                  <tr>
                    <th sm="3" > Service Item </th>
                    <th sm="1" > Unit Type </th>
                    <th sm="1" > Units </th>
                    <th sm="2" > Units Completed </th>
                    <th sm="4" > Units To Be Completed </th>
                    <th sm="1" > Units Remaining </th>
                  </tr>
                </thead>
                <tbody>
                  {this.state.supplementary_service_order_lines_attributes.map((service_order_line, index) => 
                  (<tr key={service_order_line.id}>
                    <td sm="3">{service_order_line.service_item.display_name}</td>
                    <td sm="1">{service_order_line.unit_type}</td>
                    <td sm="1">{service_order_line.units}</td>
                    <td sm="2">{service_order_line.units_completed}</td>
                    <td sm="4"><SXFieldGroup errors={this.state.errors[index].error} 
                          id={service_order_line.id} 
                          name="units_to_be_completed" 
                          defaultValue={parseFloat(service_order_line.units) - parseFloat(service_order_line.units_completed)} 
                          type="type" 
                          onChange = {(e) =>this.onChangeOfInput(e, index)}
                          disabled ={parseFloat(service_order_line.units) == parseFloat(service_order_line.units_completed)? true:false} />
                    </td>
                    <td sm="1" >{service_order_line.units_remaining}</td>
                  </tr>)
                  )}
                </tbody>
        </SXTable>
      </SXFormHorizontal>

      </SXModal>
      </div>
      );
  }

}
ExecuteTaskForm.defaultProps={
  modalTitle: 'Execute Service'
}
const validateExecuteForm = (errors) => {
  let valid = true;
  errors.forEach((error)=> error.error.length > 0 && (valid=false) );
  return valid;
}
const ExecuteFormErrorContainer =(props)=>{
   var Card = ReactBootstrap.Card;
   return (
    <Card  style={{ backgroundColor: '#FFF9D8',  margin: '10px', width: 'auto' }}>
    <Card.Body>
      <Card.Title style={{font: '20px'}}>The following errors prevented the form from being submitted</Card.Title>
      <ol type="1">
      <Card.Text className="so_error_list">
      
        {(props.errors).map((error,index)  => ( 
         (error.error!='')? (
          <li 
          key={index}
          id={error}
                   >
          {error.error}
        </li>):null))
      }
        </Card.Text>
        </ol>
        </Card.Body>
      </Card>
      );
  
}
