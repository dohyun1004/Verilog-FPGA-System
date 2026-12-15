int bubble_sort(int *arr, int num);
void swap(int *a, int *b);

void main(void) {
    int data[6] = {5,3,1,2,4};
    int lui = 0;
    bubble_sort(data, 5);
    lui = 0x12345678;
    while(1);   // halt
}

int bubble_sort(int *arr, int num) {
    int i, j;
    for(i = 0; i < (num-1); i++) {
        for(j = 0; j < (num-1-i); j++) {
            if(arr[j] < arr[j+1])
                swap(&arr[j], &arr[j+1]);
        }
    }
    return 0;
}

void swap(int *a, int *b) {
    int temp;
    temp = *a;
    *a = *b;
    *b = temp;
}
