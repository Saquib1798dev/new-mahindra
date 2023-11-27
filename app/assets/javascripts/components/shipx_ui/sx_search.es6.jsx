class SXSearch extends React.Component {
  constructor(props)
  {
    super(props);
    this.state ={
      searchText:""
    }
  }
  
  onSearchTextChange(e) {
    this.setState({searchText: e.target.value});
  }

  search(e) {
    e.preventDefault();
    if (this.state.searchText != null && this.state.searchText.trim() != "" ) {
      this.props.search(e, this.state.searchText);
      
    }
    //jquery blockUI was coming. Just unblock it quickly. We don't need it.
    setTimeout($.unblockUI, 2);
    
  }
  onBackButtonPressed(e)
  {
    this.setState({searchText:""}, ()=> {this.props.onBackButtonPressed(e)}); //resetting the search Text
  }
  

  render() {
    var Form = ReactBootstrap.Form;
    var InputGroup = ReactBootstrap.InputGroup;
    var Button = ReactBootstrap.Button;
    var Row = ReactBootstrap.Row;
    var Col = ReactBootstrap.Col;

    return (
      <Row className="float-right p-0">
        <Col sm="11">
        <Form onSubmit = {(e) => this.search(e)} className="mx-0 p-0">
        <InputGroup  >
          <Form.Control type="text" placeholder="Search Query" value={this.state.searchText} id ="search_text_field" onChange = {(e) => this.onSearchTextChange(e)} />
          <InputGroup.Append>
            <Button variant="link" className="fa fa-search" onClick = {(e) => this.search(e)} />
          </InputGroup.Append>
        </InputGroup>
        </Form>
        </Col>
        <Col sm="1" className="p-0 mx-0">
        {
              this.props.searched?(<i className="fa fa-reply tipsy_tag" title="Back" onClick={(e) =>  this.onBackButtonPressed(e)} style={{"color": "blue", "cursor": "pointer"}}/>):null
        }
        </Col>
      </Row>
    );
  }
}
