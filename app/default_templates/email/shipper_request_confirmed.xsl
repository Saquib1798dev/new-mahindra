<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Hello,

<xsl:value-of select="booked-with-service-provder-name"/> has been assigned for the request# <xsl:value-of select="reference-number"/>. Service provider will pick up consignment on <xsl:value-of select="ready-for-pickup-at"/>.

Additional details of this request are as below.

Origin                : <xsl:value-of select="origin-full-name"/>
Destination           : <xsl:value-of select="destination-full-name"/>
Total weight          : <xsl:value-of select="chargable-weight"/>&#160;<xsl:value-of select="weight-measure"/>
Total pieces          : <xsl:value-of select="number-of-packages"/>
<xsl:if test="is-ftl = 'true'"> 
Type of Vehicle       : <xsl:value-of select="truck-details"/>
</xsl:if>   

For more details on the request, please check the request online.
--
Powered by www.shipx.in
</xsl:template>
</xsl:stylesheet>
