(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 plane4 plane5 plane6 - aircraft
            person1 person2 person3 person4 person5 person6 person7 person8 - person
            city0 city1 city2 city3 city4 city5 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 283)
         (= (citythreat city2) 787)
         (= (citythreat city3) 235)
         (= (citythreat city4) 192)
         (= (citythreat city5) 0)
         
; city1
         (= (timeTerre city0 city1) 1989)
         (route city0 city1)
         (= (timeTerre city1 city0) 1989)
         (route city1 city0)
         (= (timeTerre city5 city1) 1019)
         (route city5 city1)
         (= (timeTerre city1 city5) 1019)
         (route city1 city5)
         (= (timeTerre city1 city2) 586)
         (route city1 city2)
         (= (timeTerre city1 city3) 660)
         (route city1 city3)
         (= (timeTerre city1 city4) 1551)
         (route city1 city4)
         
; city2
         (= (timeTerre city0 city2) 1403)
         (route city0 city2)
         (= (timeTerre city2 city0) 1403)
         (route city2 city0)
         (= (timeTerre city5 city2) 1603)
         (route city5 city2)
         (= (timeTerre city2 city5) 1603)
         (route city2 city5)
         (= (timeTerre city2 city1) 586)
         (route city2 city1)
         (= (timeTerre city2 city3) 636)
         (route city2 city3)
         (= (timeTerre city2 city4) 1206)
         (route city2 city4)
         
; city3
         (= (timeTerre city0 city3) 1739)
         (route city0 city3)
         (= (timeTerre city3 city0) 1739)
         (route city3 city0)
         (= (timeTerre city5 city3) 1412)
         (route city5 city3)
         (= (timeTerre city3 city5) 1412)
         (route city3 city5)
         (= (timeTerre city3 city1) 660)
         (route city3 city1)
         (= (timeTerre city3 city2) 636)
         (route city3 city2)
         (= (timeTerre city3 city4) 936)
         (route city3 city4)
         
; city4
         (= (timeTerre city0 city4) 1341)
         (route city0 city4)
         (= (timeTerre city4 city0) 1341)
         (route city4 city0)
         (= (timeTerre city5 city4) 2331)
         (route city5 city4)
         (= (timeTerre city4 city5) 2331)
         (route city4 city5)
         (= (timeTerre city4 city1) 1551)
         (route city4 city1)
         (= (timeTerre city4 city2) 1206)
         (route city4 city2)
         (= (timeTerre city4 city3) 936)
         (route city4 city3)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (at plane3 city0)
         (at plane4 city0)
         (at plane5 city0)
         (at plane6 city0)
         (libre plane1)
         (libre plane2)
         (libre plane3)
         (libre plane4)
         (libre plane5)
         (libre plane6)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         (at person5 city0)
         (at person6 city0)
         (at person7 city0)
         (at person8 city0)
         
)
(:goal (and 
         (at person1 city5)
         (at person2 city5)
         (at person3 city5)
         (at person4 city5)
         (at person5 city5)
         (at person6 city5)
         (at person7 city5)
         (at person8 city5)
         (at plane1 city5)
         (at plane2 city5)
         (at plane3 city5)
         (at plane4 city5)
         (at plane5 city5)
         (at plane6 city5)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 1989 1403 1739 1341 
; Durations (C_G side) : 
; 1019 1603 1412 2331 
; Costs : 
; 283 787 235 192 
; Central flights : 
; 0 586 660 1551 
; 586 0 636 1206 
; 660 636 0 936 
; 1551 1206 936 0 