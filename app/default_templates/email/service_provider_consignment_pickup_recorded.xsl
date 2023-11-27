<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Hello,

Pick up information is recorded for consignment# <xsl:value-of select="number"/><xsl:if test="quote-reference-number != ''"> created for request <xsl:value-of select="quote-reference-number"/></xsl:if>.

Details of pick up are as below.

Service Provider      : <xsl:value-of select="service-provider-name"/>
Origin                : <xsl:value-of select="origin"/>
Destination           : <xsl:value-of select="destination"/>
Service               : <xsl:value-of select="service-name"/>
Vehicle#              : <xsl:value-of select="pickup-vehicle-number"/>
Driver Name           : <xsl:value-of select="driver-contact-info"/>

For more details on the consignment, please check consignment online.
--
Powered by www.shipx.in
</xsl:template>
</xsl:stylesheet>
