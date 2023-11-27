class AttachDocumentForm extends React.Component
{
  constructor(props)
  {
    super(props);
    this.state={ 
      document_list: [],
      document_type:'',
      file:null,
      requests: { document_type_list_request: {url: "/uiapi/attachments/get_document_type_list?attachable_type=".concat(this.props.attachable_type).concat("&attachable_id=").concat(this.props.id).concat("&company_id=").concat(this.props.company_id) } },
      errors:{
        choose_file:''
      },
      showErrors: false
    }
  }
  onDocumentTypeListRequestMount(resp, requestHadError)
  {
    if(!requestHadError)
    {
      let documentList =[];
      resp.document_type_list_request.response.document_type_list.map((type)=>
        documentList.push({value: type[1], label: type[0]}));
      this.setState({document_list: documentList, document_type:documentList[0].value });
    }
  }
  onChangeOfInput(e)
  {
    let name= e.target.name;
    let value = e.target.value;
    this.setState((prevState)=> ({
      ...prevState,
      [name]:value
      }));
  }
  handleFileInput(e)
  {
    let name = e.target.name;
    let file = e.target.files[0];
    this.setState((prevState)=> ({
      ...prevState,
      file: (typeof file == 'undefined')? null: file,
      showErrors: false,
      errors:{choose_file:''} }));
  }
  showErrorContainer(errorMsg)
  {
    this.setState((prevState)=>({...prevState, showErrors: true, file:null, errors:{choose_file: errorMsg}}));
  }
  handleSubmit(e)
  {
    const formData = new FormData();
    formData.append('document', this.state.file);
    formData.append('document_type', this.state.document_type);
    this.setState({isFetching:true});
      
    let attach_request = {url:"/uiapi/attachments/?attachable_type=".concat(this.props.attachable_type).concat("&attachable_id=").concat(this.props.id),  method: "POST", body: null, id: "attach_request"}
    request = attach_request;
    request.body = formData; 
    request.shouldPassRawData = true;
    fetchData = new FetchData(request);
    this.setState({isFetching:true})
    fetchData.execute()
      .then(response => {
        return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
       })
       .then(response => {
         if(response.ok) {
          this.props.onSuccessfulAttachment(response.body); //sending back the attachment to parent
          
         } else {
          
          let apiErrorMsg = convert_exception_array_to_string(Object.values(response.body.exception));
          //this.props.onUnsuccessfulAttachment("Sorry, unable to attach this document. ");//+apiErrorMsg);
          this.showErrorContainer(apiErrorMsg.split(","));
         }
       })
       .catch(error => {
          console.log(error);
       });
       this.setState({isFetching:false});
  }
  

  render()
  {
    var Row = ReactBootstrap.Row;
    var Col = ReactBootstrap.Col;
    var FormControl = ReactBootstrap.FormControl;
    var FormGroup = ReactBootstrap.FormGroup;
    let errorCount = 0;
    Object.keys(this.state.errors).map((error,index)  => ( 
         (this.state.errors[error]!='')?errorCount++ : null ));

    return(
      <FetchAndRender requests= {this.state.requests} onMount={(resp, requestHadError)=>this.onDocumentTypeListRequestMount(resp, requestHadError)}>
          {({responses, requestHadError}) => (
            <React.Fragment>
            {requestHadError ? (
              <div> <h3>{responses.document_type_list_request.error.exception.message}</h3> </div>
            ) : (
              <SXModal showAlert={ this.props.showAlert} title={"Attach Document"} handleDismiss={(e)=>this.props.handleDismiss(e)}
                       showOKButton={true} onOkClick={(e)=> this.handleSubmit(e)} okButtonTitle={"Upload"}>
                <b>Maximum file size allowed - 3 MB</b><br/>
                {this.state.showErrors && errorCount > 0 ? (<ErrorContainer errors={this.state.errors} title ={"Sorry, unable to attach document. Errors are as follows.."}/>) : null}
                <SXFormHorizontal  hideSubmitButton={true} horizontalValue = "true" >
                { this.state.document_list.length> 0 ?(
                        
                  <FormGroup>
                    <Row>
                      <Col>
                        <SXSelectGroup  className="custom_select" id="soAttachmentDocumentType" label = "Document Type: " name="document_type" type="select" items={this.state.document_list} onChange ={(e)=> this.onChangeOfInput(e)} />
                      </Col>
                    </Row>
                    <Row>
                      <Col>
                        <SXFileSelectGroup id="soAttachDocumentFile" label="Document:" name="document" onChange={(e)=>this.handleFileInput(e)}/>
                      </Col>
               
                    </Row>
                  </FormGroup>): null
                  }
                </SXFormHorizontal>
              </SXModal>
            )}
            </React.Fragment>
          )}
        </FetchAndRender>
         
    );
  }
}