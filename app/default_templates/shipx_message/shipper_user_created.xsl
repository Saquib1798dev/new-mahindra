<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="eventable">
Hello,

New User has been created.

Details of new user are as below.

User Name          : <xsl:value-of select="name"/>
Designation        : <xsl:value-of select="designation"/>
Email              : <xsl:value-of select="email"/>
Mobile number      : <xsl:value-of select="mobile-number"/>
Primary Facility   : <xsl:value-of select="primary-facility-name"/>

For more details on the receipt, please check receipt online.
--
Powered by www.shipx.in

</xsl:template>
</xsl:stylesheet>
