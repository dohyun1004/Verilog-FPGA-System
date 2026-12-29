/* Type your code here, or load an example. */
// RAM : base address 0x1000_0000
// GPO : base address 0x2000_0000
// GPI : base address 0x2000_1000
// GPIO : base address 0x2000_2000

// SYSTEM DEFINE
#define __IO        volatile
#define SYS_ERROR   (-1)
#define SYS_OK      (1)
#define SYS_UART_PUT_FAIL (-2)
#define SYS_UART_GET_FAIL (-3)

typedef struct {
    __IO unsigned int DDR;  // offset address 00
    __IO unsigned int ODR;  // offset address 04
} GPO_typedef;
typedef struct {
    __IO unsigned int DDR;
    __IO unsigned int IDR;
} GPI_typedef;
typedef struct {
    __IO unsigned int DDR;  // offset address 00
    __IO unsigned int IDR;  // offset address 04
    __IO unsigned int ODR;  // offset address 08
} GPIO_typedef;
typedef struct {
    __IO unsigned int CTR;
    __IO unsigned int ODR;
} FND_typedef;
typedef struct {
    __IO unsigned int STATUS;
    __IO unsigned int TX_DATA;
    __IO unsigned int RX_DATA;
} UART_typedef;

#define GPO_BASE    (0x20000000u)
#define GPI_BASE    (0x20001000u)
#define GPIO_BASE   (0x20002000u)   // hex : 0x20002000, u:unsigned
#define FND_BASE    (0x20003000u)
#define UART_BASE   (0x20004000u)

#define UART_STATUS_TX_FIFO_EMPTY  (1U << 0)
#define UART_STATUS_TX_FIFO_FULL   (1U << 1)
#define UART_STATUS_RX_FIFO_EMPTY  (1U << 2)
#define UART_STATUS_RX_FIFO_FULL   (1U << 3)

#define FND_EN_ALL 0x0Fu
#define FND_ASCII (1u << 4)

#define GPOA        (GPO_typedef *)  GPO_BASE
#define GPIB        (GPI_typedef *)  GPI_BASE
#define GPIOC       (GPIO_typedef *) GPIO_BASE
#define FND         (FND_typedef *)  FND_BASE
#define UART        (UART_typedef *) UART_BASE

void delay(int ms);

void GPO_init(GPO_typedef *gpo, unsigned int control);
void GPO_write(GPO_typedef *gpo, unsigned int wdata);

void GPI_init(GPI_typedef *gpi, unsigned int control);
unsigned int GPI_read(GPI_typedef *gpi);

void GPIO_init(GPIO_typedef *gpio, unsigned int control);
unsigned int GPIO_read(GPIO_typedef *gpio);
void GPIO_write(GPIO_typedef *gpio, unsigned int wdata);

void FND_init(FND_typedef *fnd, unsigned int control);
void FND_ascii(FND_typedef *fnd, const unsigned char *s);

int UART_putc(UART_typedef *uart, unsigned char wdata);
int UART_getc(UART_typedef *uart, unsigned char *rdata);

void APP_init();

int main() {
    
    APP_init();
    unsigned int cnt = 0;
    unsigned int led_mask = 0xff;
    unsigned char ascii_buffer[4] = {'0', '0', '0', '0'};
    FND_ascii(FND, ascii_buffer);
    
    while(1) {
        GPO_write(GPOA, GPI_read(GPIB) & led_mask);
        GPIO_write(GPIOC, (GPIO_read(GPIOC) >> 4) & led_mask);
        unsigned char uart_data;
        while (UART_getc(UART, &uart_data) == SYS_OK) {
            while(UART_putc(UART, uart_data) 
                  != SYS_OK);
            ascii_buffer[3] = ascii_buffer[2];
            ascii_buffer[2] = ascii_buffer[1];
            ascii_buffer[1] = ascii_buffer[0];
            ascii_buffer[0] = uart_data;
            FND_ascii(FND, ascii_buffer);
        }

        cnt++;
        if (cnt == 50) {
            led_mask ^= 0xff;
            cnt = 0;
        }
        delay(10);

    };   // loop

    return 0;
}
void delay(int ms) {
    // 100Mhz, 1 loop = 26 clk (-O1)
    int temp = 0;
    for (volatile int i = 0; i< ms*4000 ; i++) {
            temp++;
    }
}
// GPO_init
void GPO_init(GPO_typedef *gpo, unsigned int control) {
    gpo->DDR = control;
}
void GPO_write(GPO_typedef *gpo, unsigned int wdata) {
    gpo->ODR = wdata;
}

// GPI port init
void GPI_init(GPI_typedef *gpi, unsigned int control) {
    gpi->DDR = control;
}
unsigned int GPI_read(GPI_typedef *gpi){
    return gpi->IDR;
}

void GPIO_init(GPIO_typedef *gpio, unsigned int control) {
    gpio->DDR = control;
}
unsigned int GPIO_read(GPIO_typedef *gpio){
    return gpio->IDR;
}
void GPIO_write(GPIO_typedef *gpio, unsigned int wdata) {
    gpio->ODR = wdata;
}

void FND_init(FND_typedef *fnd, unsigned int control) {
    fnd->CTR = control;
}
void FND_ascii(FND_typedef *fnd, const unsigned char *s) {
    fnd->ODR = ((unsigned int)s[3] << 24)
             | ((unsigned int)s[2] << 16)
             | ((unsigned int)s[1] << 8)
             |  (unsigned int)s[0];
}

void APP_init() {
    GPI_init(GPIB, 0xff);
    GPO_init(GPOA, 0xff);
    GPIO_init(GPIOC, 0x0f);
    FND_init(FND, FND_EN_ALL | FND_ASCII);
}

int UART_putc(UART_typedef *uart, unsigned char wdata) {
    if (uart->STATUS & UART_STATUS_TX_FIFO_FULL)
        return SYS_UART_PUT_FAIL;
    uart->TX_DATA = (unsigned int)wdata;
    return SYS_OK;
}

int UART_getc(UART_typedef *uart, unsigned char *rdata) {
    if (uart->STATUS & UART_STATUS_RX_FIFO_EMPTY)
        return SYS_UART_GET_FAIL;
    *rdata = (unsigned char)uart->RX_DATA;
    return SYS_OK;
}
