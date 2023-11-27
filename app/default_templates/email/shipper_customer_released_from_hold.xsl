<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="eventable">
Hello,

Customer <xsl:value-of select="name"/> is released from hold.

Details of customer are as below.

Name        : <xsl:value-of select="name"/>
Type        : <xsl:value-of select="type"/>

For more details on the receipt, please check receipt online.
--
Powered by www.shipx.in

</xsl:template>
</xsl:stylesheet>
