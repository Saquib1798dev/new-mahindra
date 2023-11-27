class SXNavs extends React.Component {
  constructor(props) {
    super(props);
    this.state = {activeKey: this.props.activeNav};
  }

  handleSelect(eventKey, event) {
    // Not sure why this is not working by default
    this.setState({activeKey: eventKey});
    this.props.navHandleSelect(eventKey, event);
  }

  render() {
    var Nav = ReactBootstrap.Nav;
    var NavDropdown = ReactBootstrap.NavDropdown;
    return(
      <React.Fragment>
        <Nav variant="pills" activeKey={this.state.activeKey} onSelect={k => this.handleSelect(k)} >
          { this.props.navs.map(
            nav => (
              nav.type == "dropdown" ?  (
                <NavDropdown key={nav.eventKey} title={nav.title} id={nav.eventKey} >
                {nav.dropdowns.map(
                  dropdown => (
                    <NavDropdown.Item key={dropdown.eventKey} eventKey = {dropdown.eventKey}  id={dropdown.eventKey} disable = {nav.disabled} >
                      {dropdown.title}
                    </NavDropdown.Item>
                  )
                )}
              </NavDropdown>
            ) : (
              <Nav.Item key={nav.eventKey}   href={nav.href}  id={nav.eventKey}>
                <Nav.Link eventKey = {nav.eventKey} disabled = {nav.disabled} >{nav.title}</Nav.Link>
              </Nav.Item>
            )
          )
        )}
      </Nav>
    </React.Fragment>
    );
  }
}

SXNavs.propTypes = {
  navHandleSelect: PropTypes.func.isRequired,
  navs: PropTypes.array.isRequired,
  activeKey: PropTypes.any
}
