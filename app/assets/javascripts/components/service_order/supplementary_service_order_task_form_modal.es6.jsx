const SXDialogForm = (props) =>{
  const modalTitle = props.title;
  var Row = ReactBootstrap.Row;
  var Col = ReactBootstrap.Col;
  
  return(

    <SXModal message={props.message} showAlert={props.showModalDialog} title={modalTitle} handleDismiss={(e)=> props.handleDismiss(e)} showOKButton={true} onOkClick={(e)=> props.handleSubmit(e)}>
    <SXFormHorizontal  hideSubmitButton={true} horizontalValue = "true" >
    	<Row>
      		<Col>
    			<SXDatePicker  showTime={true} id={"date_of_occurence"} label = {<b>Date of Occurence: </b>}name={props.date_field_name} 
          defaultVal={props.date_field_default_value} onChange = {(e) => props.onChangeOfInput(e)} />
    		</Col>
    	</Row>
     
    	<Row>
    		<Col>
    			<SXFieldGroup id="taskNotes" label="Notes: " name={props.notes_field_name} type="text"  onChange = {(e) => props.onChangeOfInput(e)} />
    		</Col>
    		</Row>
    </SXFormHorizontal>
    </SXModal>
    );


}